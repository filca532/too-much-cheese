extends SceneTree

func _initialize() -> void:
	change_scene_to_file("res://farm/farm.tscn")
	run.call_deferred()

func capture(label: String) -> void:
	for i in 6:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		assert(image.save_png("res://.godot/art_"+label+".png") == OK)
		print(label, " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func measure(label: String) -> void:
	if DisplayServer.get_name() == "headless" or not "--measure" in OS.get_cmdline_user_args():
		return
	for i in 30:
		await process_frame
	var samples := PackedFloat64Array()
	for i in 120:
		var tick := Time.get_ticks_usec()
		await process_frame
		samples.append((Time.get_ticks_usec()-tick)*.001)
	samples.sort()
	print(label, " ms median ", samples[60], " p95 ", samples[113])

func run() -> void:
	await scene_changed
	var farm := current_scene
	var block: CheeseBlock = farm.get_node("Large")
	var player: Farmer = farm.get_node("Player")
	while block.updating():
		OS.delay_msec(3)
		await process_frame
	await capture("start")
	farm.journal.open()
	await capture("journal")
	farm.journal.close()
	player.position = Vector3(0,0,1.22)
	await capture("focus")
	player.position = Vector3(0,0,2.9)
	var skin := block._skin
	for chunk in block._chunks.values():
		assert(chunk.material_override == skin)
	for variety in ["emmental","cheddar","parmesano","gouda","azul"]:
		var preset: ShaderMaterial = load("res://art/"+variety+".tres")
		assert(preset.shader == skin.shader)
	for quality in [0,1,2]:
		farm.outlines = quality
		farm._apply_graphics()
		assert(farm.get_node("Player/Camera/Ink").visible == (quality > 0 and RenderingServer.get_current_rendering_method() == "forward_plus"))
		if quality == 0:
			await capture("plain")
			await measure("plain")
	await measure("ink")
	var t := HarvestTool.new()
	t.power_g = 90
	var point := Vector3(0,1.58,-.03)
	var start := Time.get_ticks_usec()
	var taken := block.use(point,t,player.bag,player.wallet)
	print("carve us ", Time.get_ticks_usec()-start)
	assert(taken > 0)
	while block.updating():
		OS.delay_msec(2)
		await process_frame
	for chunk in block._chunks.values():
		assert(chunk.material_override == skin)
	print("cut through publication us ", Time.get_ticks_usec()-start)
	player.position.z = 1.24
	await capture("cut")
	farm.get_node("HUD").banner("Prado   ·   Manos de campo","+10 % de potencia   /   La granja · 20 %","power")
	for frame in 36:
		await process_frame
	await capture("banner")
	player.position = Vector3(-2,.04,5)
	player.look_at(Vector3(3,.04,0))
	player.get_node("Camera/Hands").equip(&"knife")
	await capture("farm")
	player.get_node("Camera/Hands").equip(&"grater")
	await capture("grater")
	var screens := 0
	for child in farm.get_children():
		if child.get_script() in [preload("res://ui/shop.gd"),preload("res://ui/skills.gd")]:
			child.open()
			assert(player.modal)
			screens += 1
			await capture(child.get_script().resource_path.get_file().get_basename())
			child.close()
	assert(screens == 2)
	if DisplayServer.get_name() == "headless":
		OS.delay_msec(850)
	print("PASS art")
	quit()
