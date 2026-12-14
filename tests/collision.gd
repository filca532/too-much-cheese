extends SceneTree

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var block: CheeseBlock = preload("res://cheese/block.tscn").instantiate()
	var bag := Inventory.new()
	var tool: HarvestTool = preload("res://tools/hands.tres")
	root.add_child(block)
	await physics_frame
	await physics_frame
	var query := PhysicsRayQueryParameters3D.create(Vector3(1.625,1.625,4), Vector3(1.625,1.625,0))
	var space := block.get_world_3d().direct_space_state
	var first: Vector3 = space.intersect_ray(query).position
	var t := Time.get_ticks_usec()
	assert(block.use(first, tool, bag, null) == 1)
	assert(not block.volume.solid(Vector3i(32,32,47)))
	assert(block.volume.solid(Vector3i(33,32,47)))
	print("rebuild us ", Time.get_ticks_usec()-t)
	await physics_frame
	await physics_frame
	var second: Vector3 = space.intersect_ray(query).position
	assert(is_equal_approx(first.z - second.z, block.voxel_size))
	assert(bag.grams == block.volume.total - block.volume.remaining)
	print("PASS collision ",first," -> ",second)
	bag.free()
	quit()
