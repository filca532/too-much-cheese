extends SceneTree

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var block: CheeseBlock = preload("res://cheese/block.tscn").instantiate()
	var bag := Inventory.new()
	var tool: HarvestTool = preload("res://tools/hands.tres").duplicate()
	tool.power_g = 1
	tool.radius = 0.05
	block.profile.holes = false
	root.add_child(block)
	while block.updating():
		await process_frame
	await physics_frame
	await physics_frame
	var query := PhysicsRayQueryParameters3D.create(Vector3(1.625,1.625,4), Vector3(1.625,1.625,0))
	var space := block.get_world_3d().direct_space_state
	var first: Vector3 = space.intersect_ray(query).position
	var t := Time.get_ticks_usec()
	assert(block.use(first, tool, bag, null) == 1)
	assert(not block.volume.solid(Vector3i(32,32,47)))
	assert(block.volume.solid(Vector3i(33,32,47)))
	while block.updating():
		await process_frame
	print("rebuild us including frame waits ", Time.get_ticks_usec()-t)
	await physics_frame
	await physics_frame
	var second: Vector3 = space.intersect_ray(query).position
	assert(first.z - second.z > block.voxel_size*0.15 and first.z - second.z < block.voxel_size*1.5)
	assert(bag.grams == block.volume.total - block.volume.remaining)
	print("PASS collision ",first," -> ",second)
	for i in 12:
		var hit := space.intersect_ray(query)
		assert(not hit.is_empty() and block.use(hit.position, tool, bag, null) == 1)
		while block.updating():
			await process_frame
		await physics_frame
		await physics_frame
	assert(space.intersect_ray(query).position.z < second.z - 0.1)
	print("PASS repeated impacts")
	bag.capacity = 5000
	var drill := HarvestTool.new()
	drill.radius = 0.17
	for z in range(0,49,3):
		block.use(Vector3(1.625,1.625,z*0.05), drill, bag, null)
	while block.updating():
		await process_frame
	await physics_frame
	await physics_frame
	assert(space.intersect_ray(query).is_empty())
	assert(bag.grams == block.volume.total-block.volume.remaining)
	print("PASS tunnel")
	# A second physical block only becomes available when its footprint is clear.
	var stock: CheeseBlock = preload("res://cheese/block.tscn").instantiate()
	stock.dimensions = Vector3i(8,8,8)
	stock.stock_count = 2
	stock.position = Vector3(6,0,0)
	var marker := Node3D.new()
	root.add_child(marker)
	marker.position = stock.position
	stock.keep_clear = marker
	root.add_child(stock)
	while stock.updating():
		await process_frame
	var total := stock.volume.total
	bag.take_all()
	drill.radius = 1.0
	drill.power_g = 1000
	var done := []
	stock.completed.connect(func(): done.append(true))
	assert(stock.use(marker.position,drill,bag,null) == total)
	while stock.stock_index == 1:
		await process_frame
	for i in 12:
		await process_frame
	assert(stock.volume == null and stock.use(marker.position,drill,bag,null) == 0)
	assert(bag.grams == total and done.is_empty())
	marker.position = Vector3.ZERO
	while stock.updating():
		await process_frame
	assert(stock.use(stock.position,drill,bag,null) == total)
	assert(stock.use(stock.position,drill,bag,null) == 0)
	assert(bag.grams == 2*total and done.size() == 1)
	print("PASS finite stock")
	bag.free()
	quit()
