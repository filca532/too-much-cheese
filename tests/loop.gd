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
		if player.position.distance_to(destination) < 1.0:
			break
	Input.action_release("forward")
	Input.action_release("sprint")
	await frames(19)
	assert(player.position.distance_to(destination) < .35)

func run() -> void:
	await scene_changed
	farm = current_scene
	player = farm.get_node("Player")
	var large: CheeseBlock = farm.get_node("Large")
	var small: CheeseBlock = farm.get_node("Small")
	var stall: SaleStall = farm.get_node("Stall")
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
	Input.action_press("jump")
	await frames(10)
	assert(player.position.y > .3)
	Input.action_release("jump")
	await frames(65)
	Input.action_press("extract")
	await frames(12)
	assert(player.bag.grams == 1)
	await capture("grab")
	await frames(20)
	assert(player.bag.grams == 2 and large.volume.total-large.volume.remaining == 2)
	print("PASS hands 1 g per hit")
	# Accelerate the remaining integration checks without changing the hands resource.
	player.probe.tool = HarvestTool.new()
	for i in 22:
		player.position.x = -.99 + (i%7)*.33
		player.camera.rotation.x = -.15 * (i/7.0)
		await frames(26)
	Input.action_release("extract")
	assert(player.bag.grams == 5000 and large.volume.total-large.volume.remaining == 5000)
	assert(farm.get_node("HUD")._full.visible)
	print("PASS fill")
	player.camera.rotation.x = 0
	await walk_to(Vector3(3.4,0,1.8))
	await walk_to(stall.to_global(Vector3(0,0,2.7)))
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
	assert(player.wallet.cents == 500 and player.bag.grams == 0)
	print("PASS sale")
	await walk_to(Vector3(3.4,0,1.8))
	await walk_to(Vector3(-3.45,0,2.1))
	player.rotation = Vector3.ZERO
	player.camera.rotation.x = -.77
	await frames(6)
	assert(player.probe.target == small)
	var total := small.volume.total
	for n in 40:
		if not is_instance_valid(small):
			break
		var point := Vector3.ZERO
		for z in small.dimensions.z:
			for y in small.dimensions.y:
				for x in small.dimensions.x:
					if small.volume.solid(Vector3i(x,y,z)):
						point = (Vector3(x,y,z)+Vector3.ONE*.5)*small.voxel_size
		player.camera.look_at(small.to_global(point))
		Input.action_press("extract")
		await frames(25)
		Input.action_release("extract")
	await frames(3)
	assert(not is_instance_valid(small) and player.bag.grams == total)
	assert(farm.get_node("HUD")._progress.text.is_empty())
	print("PASS complete ",total)
	# The dummy mixer follows wall time even when physics runs accelerated.
	OS.delay_msec(350)
	await frames(10)
	quit()
