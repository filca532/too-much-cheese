extends SceneTree

var surfaces: Dictionary[Vector3i, CheeseSurface] = {}

func refresh(v: CheeseVolume) -> void:
	for key in v.dirty:
		var s := CheeseSurface.new()
		s.build(v.snapshot(key))
		surfaces[key] = s
	v.dirty.clear()

func check_closed(v: CheeseVolume) -> float:
	var edges := {}
	var normals := {}
	var volume := 0.0
	for s in surfaces.values():
		for i in range(0, s.indices.size(), 3):
			var a: Vector3 = s.vertices[s.indices[i]]
			var b: Vector3 = s.vertices[s.indices[i+1]]
			var c: Vector3 = s.vertices[s.indices[i+2]]
			volume -= a.dot(b.cross(c))/6.0
			for j in 3:
				var idx: int = s.indices[i+j]
				var p: Vector3 = s.vertices[idx]
				var q: Vector3 = s.vertices[s.indices[i+(j+1)%3]]
				var n: Vector3 = s.normals[idx]
				assert(n.is_normalized() and normals.get(p, n) == n)
				normals[p] = n
				var edge := [p, q] if p < q else [q, p]
				edges[edge] = edges.get(edge, 0) + (1 if p < q else -1)
	for balance: int in edges.values():
		assert(balance == 0)
	return volume / pow(v.step, 3)

func _initialize() -> void:
	var profile := CheeseProfile.new()
	profile.hole_count = 12
	var size := Vector3i(26, 23, 24)
	var v := CheeseVolume.new(size, 0.05, 1, profile)
	var same_profile: CheeseProfile = profile.duplicate()
	var same := CheeseVolume.new(size, 0.05, 1, profile)
	assert(v._field == same._field)
	profile.shape_seed += 1
	assert(v._field != CheeseVolume.new(size, 0.05, 1, profile)._field)
	profile.holes = false
	var plain := CheeseVolume.new(size, 0.05, 1, profile)
	assert(plain.total > v.total)
	refresh(v)
	var initial := check_closed(v)
	assert(absf(initial-v.total) < v.total*0.03)
	var tool := HarvestTool.new()
	tool.radius = 0.23
	tool.power_g = 1000
	var point := Vector3(0.4, 0.4, 0.4)
	var removed := v.carve(point, tool, 1000)
	assert(removed > 0 and v.carve(point, tool, 1000) == 0)
	assert(v.dirty.size() == 8)
	refresh(v)
	var delta := initial-check_closed(v)
	print("mesh delta ", delta, " samples, ledger ", removed, " g")
	assert(absf(delta-removed) < removed*0.1)
	for z in range(0, 24, 3):
		v.carve(Vector3(0.4, 0.4, z*0.05), tool, 1000)
		refresh(v)
	var original := check_closed(v)
	for i in 3:
		var restored := CheeseVolume.new(size,.05,1,same_profile)
		assert(restored.restore(v.pack(),v.remaining))
		assert(restored._field == v._field and restored._mass == v._mass)
		surfaces.clear()
		refresh(restored)
		assert(is_equal_approx(check_closed(restored),original))
		v = restored
	print("PASS restored seams and normals")
	tool.radius = 3.0
	tool.power_g = 50000
	var last := v.remaining
	assert(v.carve(point, tool, 50000) == last and v.remaining == 0)
	refresh(v)
	assert(check_closed(v) == 0.0)
	# Verify both the signed samples and the actual reconstructed surface.
	surfaces.clear()
	var sample := CheeseVolume.new(size,.04,1)
	refresh(sample)
	var before := check_closed(sample)
	var hands := Progression.HANDS
	assert(sample.carve(Vector3(.48,.48,0),hands,1) == 1)
	var empty := 0
	for z in size.z:
		for y in size.y:
			for x in size.x:
				if not sample.solid(Vector3i(x,y,z)):
					empty += 1
	assert(empty == 1 and sample.remaining == sample.total-1)
	refresh(sample)
	var loss := before-check_closed(sample)
	print("1 g mesh delta ",loss," samples")
	assert(loss > 0 and loss < 2)
	# A slice should reach further along the view axis and leave the seam closed.
	var slice: HarvestTool = preload("res://tools/knife.tres").duplicate()
	var center := Vector3i(12,12,12)
	for rotated in [false,true]:
		surfaces.clear()
		var wheel := CheeseVolume.new(size,.04,1)
		refresh(wheel)
		slice.orientation = Basis(Vector3.UP,PI/2) if rotated else Basis.IDENTITY
		var deep := Vector3i(2,0,0) if rotated else Vector3i(0,0,2)
		var thin := Vector3i(0,0,1) if rotated else Vector3i(1,0,0)
		var mass := wheel.carve((Vector3(center)+Vector3.ONE*.5)*.04,slice,5000)
		assert(mass == slice.power_g and wheel.total-wheel.remaining == mass)
		assert(not wheel.solid(center+deep) and wheel.solid(center+thin))
		refresh(wheel)
		check_closed(wheel)
	print("PASS surface")
	quit()
