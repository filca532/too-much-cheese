class_name CheeseVolume
extends RefCounted

var size: Vector3i
var step: float
var side: int
var remaining: int
var total: int
var dirty: Dictionary[Vector3i, bool] = {}
var _mass := PackedInt32Array()
var _field := PackedFloat32Array()
var _stride: Vector3i
var _noise := FastNoiseLite.new()
var _grams: int

func _init(dimensions: Vector3i, spacing: float, grams_per_cell: int, profile: CheeseProfile = null, chunk_size := 8) -> void:
	size = dimensions
	step = spacing
	side = chunk_size
	_grams = grams_per_cell
	var padded := size + Vector3i.ONE*2
	_stride = Vector3i(1, padded.x, padded.x*padded.y)
	_field.resize(_stride.z*padded.z)
	_field.fill(-0.5)
	_mass.resize(_field.size())
	_noise.frequency = 0.28
	if profile:
		_noise.seed = profile.shape_seed
		profile.generate(self)
	for z in size.z:
		for y in size.y:
			for x in size.x:
				var p := Vector3i(x, y, z)
				var i := _index(p)
				if not profile:
					_field[i] = 0.5
				if _field[i] > 0:
					_mass[i] = _grams
					total += _grams
				if x == 0 or y == 0 or z == 0 or x == size.x-1 or y == size.y-1 or z == size.z-1:
					dirty[p/side] = true
				elif _field[i] < 0:
					_invalidate(p)
	remaining = total

func _index(p: Vector3i) -> int:
	return p.x+1 + _stride.y*(p.y+1) + _stride.z*(p.z+1)

func set_initial(p: Vector3i, value: float) -> void:
	_field[_index(p)] = maxf(0.03, value) if value > 0 else minf(-0.03, value)

func sample(p: Vector3i) -> float:
	return _field[_index(p)]

func inside(p: Vector3i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < size.x and p.y < size.y and p.z < size.z

func solid(p: Vector3i) -> bool:
	return inside(p) and _mass[_index(p)] > 0

# An edge owns four dual cells. Their corners can cross a chunk corner diagonally.
func _invalidate(p: Vector3i) -> void:
	var lo := (p-Vector3i.ONE).max(Vector3i.ZERO)/side
	var hi := (p+Vector3i.ONE).min(size-Vector3i.ONE)/side
	for z in range(lo.z, hi.z+1):
		for y in range(lo.y, hi.y+1):
			for x in range(lo.x, hi.x+1):
				dirty[Vector3i(x, y, z)] = true

# Compact immutable snapshot for a worker, with one sample of overlap on all sides.
func snapshot(key: Vector3i) -> Dictionary:
	var start := key*side
	var end := (start+Vector3i.ONE*side).min(size)
	var data := PackedFloat32Array()
	for z in range(start.z-1, end.z+1):
		for y in range(start.y-1, end.y+1):
			var i := _index(Vector3i(start.x-1, y, z))
			data.append_array(_field.slice(i, i+end.x-start.x+2))
	return { "start": start, "dims": end-start+Vector3i.ONE*2, "data": data, "step": step }

func carve(point: Vector3, tool: HarvestTool, space: int) -> int:
	var budget := mini(tool.power_g, space)
	if budget <= 0 or remaining == 0:
		return 0
	var center := point / step - Vector3.ONE * 0.5
	var radius := tool.radius / step
	var span := Vector3.ONE * (radius*1.2+1.5)
	var slicing := tool.pattern == HarvestTool.Pattern.SLICE
	if slicing:
		# Thin across the blade, long along the camera ray.
		var axes := tool.orientation
		span = (axes.x.abs()*.45*tool.width + axes.y.abs()*1.25 + axes.z.abs()*2.2*tool.depth)*(radius+1.5)
	var lo := Vector3i((center-span).ceil()).max(Vector3i.ZERO)
	var hi := Vector3i((center+span).floor()).min(size-Vector3i.ONE)
	var distances := PackedFloat32Array()
	var candidates := PackedInt64Array()
	var extent := hi-lo+Vector3i.ONE
	if extent.x <= 0 or extent.y <= 0 or extent.z <= 0:
		return 0
	var phase := center * 0.37
	for z in range(lo.z, hi.z+1):
		for y in range(lo.y, hi.y+1):
			for x in range(lo.x, hi.x+1):
				var p := Vector3i(x, y, z)
				var delta := (Vector3(p)-center)*Vector3(1.0, 1.08, 0.96)
				var d := delta.abs()[delta.abs().max_axis_index()] if tool.pattern == HarvestTool.Pattern.BOX else delta.length()
				if slicing:
					var local := (Vector3(p)-center)*tool.orientation
					d = (local / Vector3(.45*tool.width,1.25,2.2*tool.depth)).length()
				else:
					d *= 1.0 + 0.12*_noise.get_noise_3dv(Vector3(p)+phase)
				if d <= radius and solid(p):
					# Sort by distance with the local index as a deterministic tie breaker.
					candidates.append((int(d*1000000.0) << 32) | distances.size())
				distances.append(d)
	candidates.sort()
	var removed := 0
	var cut := radius
	var changed := 0
	for j in candidates.size():
		var k := candidates[j] & 0xffffffff
		var p := lo + Vector3i(k%extent.x, (k/extent.x)%extent.y, k/(extent.x*extent.y))
		var i := _index(p)
		var amount := mini(_mass[i], budget-removed)
		_mass[i] -= amount
		removed += amount
		if _mass[i] == 0:
			changed += 1
		else:
			_field[i] = minf(_field[i], 0.5*float(_mass[i])/_grams)
			_invalidate(p)
		if removed == budget:
			if j+1 < candidates.size():
				cut = (distances[k]+distances[candidates[j+1] & 0xffffffff])*0.5
			break
	remaining -= removed
	if changed == 0:
		return removed
	# Clip the distance field, preserving the ledger sign even for equidistant ties.
	var k := 0
	for z in range(lo.z, hi.z+1):
		for y in range(lo.y, hi.y+1):
			for x in range(lo.x, hi.x+1):
				var p := Vector3i(x, y, z)
				var i := _index(p)
				var d := distances[k]-cut
				k += 1
				if d > 1.4:
					continue
				var next := maxf(0.12, d) if _mass[i] > 0 else minf(-0.12, d)
				if next < _field[i]:
					_field[i] = next
					_invalidate(p)
	return removed


# The field's sign encodes occupancy. Only densities above 1 need a separate ledger.
func pack() -> PackedByteArray:
	var bytes := _field.to_byte_array()
	if _grams > 1:
		bytes.append_array(_mass.to_byte_array())
	return bytes.compress(FileAccess.COMPRESSION_ZSTD)

func restore(data: PackedByteArray, expected: int) -> bool:
	var length := _field.size()*4
	var bytes := data.decompress(length*(2 if _grams > 1 else 1),FileAccess.COMPRESSION_ZSTD)
	if bytes.size() != length*(2 if _grams > 1 else 1):
		return false
	var field := bytes.slice(0,length).to_float32_array()
	var ledger := bytes.slice(length).to_int32_array() if _grams > 1 else PackedInt32Array()
	var sum := 0
	for i in field.size():
		var n := ledger[i] if _grams > 1 else int(field[i] > 0)
		if not is_finite(field[i]) or n < 0 or n > _mass[i] or (n > 0) != (field[i] > 0):
			return false
		_mass[i] = n
		sum += n
	if sum != expected:
		return false
	remaining = sum
	_field = field
	for z in range(0,size.z,side):
		for y in range(0,size.y,side):
			for x in range(0,size.x,side):
				dirty[Vector3i(x,y,z)/side] = true
	return true

func fragments() -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	for i in _mass.size():
		if _mass[i]:
			cells.append(Vector3i(i%_stride.y,(i%_stride.z)/_stride.y,i/_stride.z)-Vector3i.ONE)
	return cells

func islands(cells: Array[Vector3i]) -> Array[Vector3i]:
	var seen := {}
	var markers: Array[Vector3i] = []
	for cell in cells:
		if seen.has(cell):
			continue
		markers.append(cell)
		var queue := [cell]
		seen[cell] = true
		while queue:
			var p: Vector3i = queue.pop_back()
			for dir: Vector3i in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.UP,Vector3i.DOWN,Vector3i.BACK,Vector3i.FORWARD]:
				var next := p+dir
				if solid(next) and not seen.has(next):
					queue.append(next)
					seen[next] = true
	return markers

func sweep(cells: Array[Vector3i], budget: int) -> int:
	var taken := 0
	for p in cells:
		if taken >= budget:
			break
		var i := _index(p)
		var n := mini(budget-taken,_mass[i])
		taken += n
		_mass[i] -= n
		_field[i] = -.5 if not _mass[i] else minf(_field[i],.5*_mass[i]/_grams)
		_invalidate(p)
	remaining -= taken
	return taken
