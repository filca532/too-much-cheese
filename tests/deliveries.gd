extends SceneTree

const D = preload("res://data/world.gd")

func _initialize() -> void:
	change_scene_to_file("res://farm/farm.tscn")
	run.call_deferred()

func run() -> void:
	await scene_changed
	var farm = current_scene
	var player: Farmer = farm.get_node("Player")
	var world = farm.world
	assert(not world.delivery_left())
	for id in world.blocks("farm"):
		assert(world.remove(id,world.left[id]))
	await process_frame
	var wheel: CheeseBlock = farm.blocks.delivery
	while wheel.updating():
		OS.delay_msec(2)
		await process_frame
	assert(wheel.volume.total == D.DELIVERY_MASS)
	var point := wheel.to_global(Vector3(wheel.volume.fragments()[0]+Vector3i.ONE)*D.STEP)
	var n := wheel.use(point,player.probe.tool,player.bag,player.wallet)
	assert(n > 0 and n == player.bag.grams and world.delivered_g == n and world.delivery_left() == wheel.volume.remaining)
	var data: Dictionary = farm.store.snapshot(player,world)
	assert(farm.store.validate(data,player,world))
	assert(data.volumes.delivery.remaining == wheel.volume.remaining)
	data.delivered_g += 1
	assert(not farm.store.validate(data,player,world))
	for i in D.DELIVERY_COUNT:
		assert(world.take_delivery(world.delivery_left()))
	assert(not world.take_delivery(1) and not world.delivery_left())
	print("PASS finite deliveries, physical extraction, saved mass and exhaustion")
	quit()
