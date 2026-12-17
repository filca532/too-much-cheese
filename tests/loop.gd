extends SceneTree

var player: Farmer
var farm: Node3D

func _initialize() -> void:
	change_scene_to_file("res://farm/farm.tscn")
	run.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func capture(label: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/" + label + ".png")

func walk_to(destination: Vector3) -> void:
	destination.y = player.position.y
	player.look_at(destination)
	Input.action_press("forward")
	Input.action_press("sprint")
	for i in 200:
		await physics_frame
		var stopping_distance := player.velocity.length_squared()/(2*player.braking)
		if player.position.distance_to(destination) < stopping_distance+.06:
			break
	Input.action_release("forward")
	Input.action_release("sprint")
	await frames(23)
	assert(player.position.distance_to(destination) < .35)

func run() -> void:
	await scene_changed
	farm = current_scene
	player = farm.get_node("Player")
	var large: CheeseBlock = farm.get_node("Large")
	var small: CheeseBlock = farm.get_node("Small")
	var stall: SaleStall = farm.get_node("Stall")
	while large.updating() or small.updating():
		OS.delay_msec(2)
		await process_frame
	await frames(24)
	print("mouse ",Input.mouse_mode, " shift ",InputMap.action_get_events("sprint")[0].as_text())
	await capture("spawn")
	assert(player.is_on_floor())
	var turn := InputEventMouseMotion.new()
	turn.position = root.get_visible_rect().get_center()
	turn.screen_relative = Vector2(90, 45)
	turn.relative = turn.screen_relative
	root.push_input(turn, true)
	assert(player.rotation.y < 0 and player.camera.rotation.x < 0)
	turn.screen_relative *= -1
	turn.relative = turn.screen_relative
	root.push_input(turn, true)
	var release := InputEventAction.new()
	release.action = &"release_mouse"
	release.pressed = true
	root.push_input(release, true)
	assert(not player.controls_active and not player.probe.input_enabled)
	var click := InputEventMouseButton.new()
	click.position = turn.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	assert(player.controls_active and player.probe.wait_release)
	click.pressed = false
	root.push_input(click, true)
	Input.action_press("forward")
	var info := InputEventKey.new()
	info.physical_keycode = KEY_I
	info.pressed = true
	root.push_input(info, true)
	turn.screen_relative = Vector2.ZERO
	for i in 12:
		turn.relative = Vector2(1 if i%2 == 0 else -1, 0)
		var yaw := player.rotation.y
		root.push_input(turn, true)
		assert(is_equal_approx(player.rotation.y, yaw - turn.relative.x * player.sensitivity))
		await frames(1)
	assert(farm.get_node("HUD")._info.text.contains("ms"))
	info.pressed = false
	root.push_input(info, true)
	info.pressed = true
	root.push_input(info, true)
	assert(not farm.get_node("HUD")._info.visible)
	print("PASS camera while walking")
	await frames(10)
	Input.action_release("forward")
	await frames(12)
	print("position ",player.position)
	assert(player.probe.target == large)
	assert(player.bag.capacity == 100 and player.wallet.cents == 0)
	assert(player.probe.tool.reach == 1.5 and player.probe.tool.interval == 0.5)
	assert(stall.position.length() >= 4 and stall.position.length() <= 6)
	Input.action_press("jump")
	await frames(10)
	assert(player.position.y > .3)
	Input.action_release("jump")
	await frames(65)
	Input.action_press("extract")
	await frames(12)
	assert(player.bag.grams == 1)
	assert(farm.get_node("HUD")._progress.text.contains("624 g"))
	await capture("grab")
	await frames(50)
	assert(player.bag.grams == 1 and large.volume.total-large.volume.remaining == 1)
	Input.action_release("extract")
	print("PASS hands 1 g, no repeat while locked")
	for i in 125:
		if player.bag.free_space() == 0:
			break
		player.position.x = -.18 + (i%10)*.04
		player.camera.rotation.x = -.02 * (i/10 % 6)
		await frames(1)
		Input.action_press("extract")
		await frames(30)
		Input.action_release("extract")
		while large.updating():
			OS.delay_msec(1)
			await process_frame
	Input.action_release("extract")
	assert(player.bag.grams == 100 and large.volume.total-large.volume.remaining == 100)
	assert(player.probe.tool.power_g == 1)
	assert(farm.get_node("HUD")._full.visible)
	print("PASS fill")
	await capture("carved")
	player.camera.rotation.x = 0
	await walk_to(stall.to_global(Vector3(0,0,2.15)))
	player.rotation = stall.rotation
	await frames(6)
	assert(player.probe.target == stall)
	assert(not farm.get_node("HUD")._full.visible)
	await capture("sale")
	for i in 2:
		Input.action_press("interact")
		await frames(3)
		Input.action_release("interact")
		await frames(3)
	assert(player.wallet.cents == 100 and player.bag.grams == 0)
	# Two more full loads now fund both starter skills.
	for trip in 2:
		while player.bag.free_space():
			var cell := large.volume.fragments().front() as Vector3i
			var point := large.to_global((Vector3(cell)+Vector3.ONE*.5)*large.voxel_size)
			assert(large.use(point,player.probe.tool,player.bag,null) > 0)
		assert(stall.market.sell(player.bag,player.wallet) == 100)
	var store: SaleStall = farm.get_node("Shop")
	await walk_to(store.to_global(Vector3(0,0,2.15)))
	player.rotation = store.rotation
	await frames(5)
	assert(player.probe.target == store)
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	assert(player.modal)
	await capture("first_shop")
	for child in farm.get_children():
		if child.get_script() == preload("res://ui/skills.gd"):
			child.select(player.progress.find("power"))
			child.transact(player.progress.find("power"))
			assert(player.probe.tool.power_g == 2 and player.wallet.cents == 240)
			child.select(player.progress.find("bag"))
			child.transact(player.progress.find("bag"))
			child.close()
	assert(player.bag.capacity == 150 and player.wallet.cents == 120)
	print("PASS sale and first upgrade")
	# Equip the late manual kit to clear the small block in one load.
	assert(small.locked)
	assert(farm.world.remove("meadow",farm.world.left.meadow))
	assert(not player.probe.continuous_enabled)
	for u in player.progress.TREE.items:
		player.progress.levels[u.id] = 1
	assert(player.progress.equip("knife"))
	await walk_to(Vector3(1.7,0,1.4))
	await walk_to(Vector3(-3.54,0,1.9))
	player.rotation = Vector3.ZERO
	player.camera.rotation.x = -.36
	await frames(6)
	assert(player.probe.target == small)
	var total := small.volume.total
	for n in 250:
		if not is_instance_valid(small):
			break
		var point := Vector3.ZERO
		for z in small.dimensions.z:
			for y in small.dimensions.y:
				for x in small.dimensions.x:
					if small.volume.solid(Vector3i(x,y,z)):
						point = (Vector3(x,y,z)+Vector3.ONE*.5)*small.voxel_size
		player.camera.look_at(small.to_global(point))
		if small.pieces:
			small.gather(player.camera.global_position,player.probe.tool,player.bag)
		Input.action_press("extract")
		await frames(28)
		while is_instance_valid(small) and small.updating():
			OS.delay_msec(1)
			await process_frame
		Input.action_release("extract")
	await frames(3)
	assert(not is_instance_valid(small) and player.bag.grams == total)
	assert(farm.get_node("HUD")._progress.text.is_empty())
	assert(not player.hold_unlocked and not player.probe.continuous_enabled)
	assert(farm.world.remove("hay",farm.world.left.hay))
	assert(player.hold_unlocked and player.probe.continuous_enabled)
	print("PASS Gouda ",total," g stays locked, Cheddar unlocks continuous extraction")
	await frames(40)
	# The dummy mixer follows wall time even when physics runs accelerated.
	OS.delay_msec(850)
	await frames(10)
	quit()
