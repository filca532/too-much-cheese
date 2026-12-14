extends SceneTree

func _initialize() -> void:
	var v := CheeseVolume.new(Vector3i(48, 16, 16), 0.05, 1)
	var tool := HarvestTool.new()
	v.dirty.clear()
	assert(v.carve(Vector3(0.8, 0.2, 0), tool, 12) == 12)
	assert(v.dirty.size() == 2 and not v.solid(Vector3i(16, 4, 0)))
	assert(v.carve(Vector3.ZERO, tool, 0) == 0)
	assert(v.carve(Vector3.ZERO, tool, 7) == 7)
	assert(v.remaining == v.total - 19)
	v = CheeseVolume.new(Vector3i(3, 3, 3), 0.05, 3)
	assert(v.carve(Vector3.ZERO, tool, 1) == 1)
	assert(v.carve(Vector3.ZERO, tool, 5000) == 80)
	assert(v.carve(Vector3.ZERO, tool, 5000) == 0)
	assert(v.remaining == 0)
	print("PASS volume")
	quit()
