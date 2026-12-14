class_name CheeseVolume
extends RefCounted

const SIDE := 8
const DIRS: Array[Vector3i] = [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i.BACK, Vector3i.FORWARD]
var size: Vector3i
var step: float
var remaining: int
var total: int
var dirty: Dictionary[Vector3i, bool] = {}
var _mass := PackedInt32Array()

func _init(dimensions: Vector3i, spacing: float, grams_per_cell: int) -> void:
	size = dimensions
	step = spacing
	_mass.resize(size.x * size.y * size.z)
	_mass.fill(grams_per_cell)
	total = _mass.size() * grams_per_cell
	remaining = total
	var last := (size - Vector3i.ONE) / SIDE
	for z in last.z + 1:
		for y in last.y + 1:
			for x in last.x + 1:
				if x == 0 or y == 0 or z == 0 or x == last.x or y == last.y or z == last.z:
					dirty[Vector3i(x, y, z)] = true

func _index(p: Vector3i) -> int:
	return p.x + size.x * (p.y + size.y * p.z)

func inside(p: Vector3i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < size.x and p.y < size.y and p.z < size.z

func solid(p: Vector3i) -> bool:
	return inside(p) and _mass[_index(p)] > 0

func _invalidate(p: Vector3i) -> void:
	var chunk := p / SIDE
	dirty[chunk] = true
	for direction in DIRS:
		var neighbor := p + direction
		if inside(neighbor) and neighbor / SIDE != chunk:
			dirty[neighbor / SIDE] = true

func carve(point: Vector3, tool: HarvestTool, space: int) -> int:
	var budget := mini(tool.power_g, space)
	if budget <= 0 or remaining == 0:
		return 0
	var center := point / step - Vector3.ONE * 0.5
	var radius := tool.radius / step
	var lo := Vector3i((center - Vector3.ONE * radius).ceil()).max(Vector3i.ZERO)
	var hi := Vector3i((center + Vector3.ONE * radius).floor()).min(size - Vector3i.ONE)
	# Bucket nearby cells by squared distance to remove the closest material first.
	var buckets: Dictionary[int, Array] = {}
	for z in range(lo.z, hi.z + 1):
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var p := Vector3i(x, y, z)
				var d := Vector3(p).distance_squared_to(center)
				if tool.pattern == HarvestTool.Pattern.SPHERE and d > radius * radius:
					continue
				if solid(p):
					var key := int(d * 10.0)
					if not buckets.has(key):
						buckets[key] = []
					buckets[key].append(p)
	var keys := buckets.keys()
	keys.sort()
	var removed := 0
	for key: int in keys:
		for p: Vector3i in buckets[key]:
			var i := _index(p)
			var amount := mini(_mass[i], budget - removed)
			_mass[i] -= amount
			remaining -= amount
			removed += amount
			if _mass[i] == 0:
				_invalidate(p)
			if removed == budget:
				return removed
	return removed
