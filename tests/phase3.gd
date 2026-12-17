extends SceneTree

const D = preload("res://data/world.gd")
const SAVE := "user://phase3-test.sav"
var farm
var player: Farmer
var market: Market

func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--phase3-test"):
		quit(1)
		return
	run.call_deferred()

func scene() -> void:
	change_scene_to_file("res://farm/farm.tscn")
	await scene_changed
	farm = current_scene
	player = farm.get_node("Player")
	market = farm.get_node("Stall/Market")
	assert(farm.store.path == SAVE)
	while farm.blocks.values().any(func(b): return b.updating()):
		OS.delay_msec(2)
		await process_frame
	await physics_frame
	await physics_frame

func check_legacy() -> void:
	var store = farm.store
	var old: Dictionary = store.snapshot(player,farm.world)
	old.erase("legacy")
	old.version = 1
	old.levels = {"depth":1,"master":1,"prado_grip":1}
	old.left = old.left.duplicate()
	old.opened = old.opened.duplicate()
	for id in D.BLOCKS:
		old.left[id] = D.mass(id,true)
	var b: Dictionary = D.BLOCKS.mill
	var v := CheeseVolume.new(b.size,D.STEP,1,D.profile(b))
	var hit := (Vector3(v.fragments().front())+Vector3.ONE*.5)*D.STEP
	old.extracted = v.carve(hit,player.probe.tool,10)
	old.left.mill -= old.extracted
	old.opened.mill = true
	old.fields.mill = v.pack()
	var bytes := var_to_bytes(old)
	var path := SAVE+".legacy"
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(store.digest(bytes))
	file.store_buffer(bytes)
	file.close()
	var data: Dictionary = store.read(path)
	assert(data.legacy and store.validate(data,player,farm.world))
	assert(data.levels == old.levels and data.cash == old.cash)
	assert(data.volumes.mill.pack() == old.fields.mill and data.volumes.mill.remaining == old.left.mill)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS v1 field migration")

func run() -> void:
	if not "--resume" in OS.get_cmdline_user_args():
		for suffix in ["",".bak",".tmp"]:
			if FileAccess.file_exists(SAVE+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
		await scene()
		assert(player.bag.capacity == 100 and not player.wallet.cents)
		check_legacy()
		farm.journal.open()
		assert(player.modal and farm.journal.visible)
		farm.journal.close()
		var first: CheeseBlock = farm.blocks.meadow
		assert(farm.blocks.mill.use(D.BLOCKS.mill.pos,player.probe.tool,player.bag,null) == 0)
		var total := 0
		while first.volume.remaining > 25:
			var v := first.volume
			var point := first.to_global((Vector3(v.fragments().front())+Vector3.ONE*.5)*v.step)
			var n := first.use(point,player.probe.tool,player.bag,null)
			assert(n > 0)
			total += n
			if not player.bag.free_space():
				assert(market.sell(player.bag,player.wallet) > 0)
				assert(market.sell(player.bag,player.wallet) == 0)
				if not player.progress.level("power") and player.wallet.cents >= player.progress.price(player.progress.find("power")):
					assert(player.progress.buy(player.progress.find("power"),player.wallet))
					await process_frame
					await process_frame
					assert(FileAccess.file_exists(SAVE))
		assert(first.pieces and first.markers and not farm.world.gifts)
		var left := first.volume.remaining
		assert(first.gather(Vector3.ONE*100,player.probe.tool,player.bag) == 0)
		player.bag.deposit(Progression.RAW,player.bag.free_space()-1)
		assert(first.gather(player.camera.global_position+Vector3.FORWARD,player.probe.tool,player.bag) == 1)
		assert(first.volume.remaining == left-1)
		player.bag.take_all()
		while first.volume.remaining:
			var n := first.gather(D.BLOCKS.meadow.pos,player.probe.tool,player.bag)
			assert(n > 0)
			total += n
		assert(total+1 == 625 and player.probe.tool.power_g == 2)
		assert(not farm.world.remove("meadow",1))
		farm.world.grant("grip")
		assert(player.probe.tool.power_g == 2 and farm.world.gifts.size() == 1)
		assert(not farm.blocks.mill.locked and not farm.blocks.hay.locked and farm.blocks.ridge.locked)
		player.bag.take_all()
		player.wallet.credit(8000)
		assert(player.progress.buy(player.progress.find("knife"),player.wallet))
		player.wallet.credit(300000)
		for skill in ["edge","depth","steel","cut","artisan","master"]:
			assert(player.progress.buy(player.progress.find(skill),player.wallet))
		for id in ["mill","hay"]:
			var b: CheeseBlock = farm.blocks[id]
			assert(b.use(D.BLOCKS[id].pos+Vector3.UP*.15,player.probe.tool,player.bag,null) > 0)
		player.bag.process_batch(player.probe.tool)
		assert(player.bag.contents().size() == 2)
		player.rotation.y = .54
		player.camera.rotation.x = -.3
		await process_frame
		farm.autosave = 60
		await physics_frame
		await physics_frame
		assert(farm.store.read(SAVE).fields.size() == 2)
		OS.delay_msec(850)
		print("PASS first completion, capacity, purchase, branching, mixed varieties, save ",farm.store.size)
		farm.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		return

	await scene()
	var data: Dictionary = farm.store.read(SAVE)
	assert(not player.hold_unlocked)
	assert(not farm.blocks.has("meadow") and farm.world.gifts.size() == 1)
	assert(player.progress.equipped == "knife" and player.progress.level("power"))
	assert(player.progress.unlocked(player.progress.stars.knife) and player.progress.level(player.progress.stars.knife.mastery))
	assert(is_equal_approx(player.rotation.y,.54) and is_equal_approx(player.camera.rotation.x,-.3))
	var size: int = farm.store.size
	for i in 3:
		assert(player.bag.contents().size() == 2 and player.wallet.cents == data.cash)
		assert(player.bag.amount(player.probe.tool.output) == farm.world.extracted-625)
		for id in data.fields:
			var b: CheeseBlock = farm.blocks[id]
			assert(b.volume.pack() == data.fields[id] and b.volume.remaining == data.left[id])
			assert(b._chunks.size() > 0)
			var center: Vector3 = D.BLOCKS[id].pos
			var ray := PhysicsRayQueryParameters3D.create(center+Vector3.UP*2,center)
			assert(b.get_world_3d().direct_space_state.intersect_ray(ray).collider == b)
		assert(farm.save_game() and farm.store.size == size)
		print("PASS reload ",i," bytes ",size," save/load ms ",farm.store.save_ms," / ",farm.store.load_ms)
		await scene()
	var broken := FileAccess.open(SAVE,FileAccess.WRITE)
	broken.store_string("incomplete")
	broken.close()
	await scene()
	assert(farm.store.protected and player.wallet.cents == data.cash and not farm.save_game())
	assert(FileAccess.get_file_as_string(SAVE) == "incomplete")
	assert(farm.save_game(true))
	print("PASS backup recovery")
	var w = farm.world
	for id in ["mill","hay","ridge"]:
		assert(w.remove(id,w.left[id]))
		assert(player.probe.continuous_enabled == (id != "mill"))
	assert(not w.rewards.has("workshop"))
	assert(w.remove("peak",25000) and w.rewards.has("workshop") and not w.rewards.has("blueprint"))
	assert(w.remove("peak",w.left.peak))
	assert(w.gifts.size() == 5 and w.rewards.has("blueprint") and w.progress("farm") == 1)
	assert(player.bag.capacity == 150 and market.bonus_percent == 5)
	await process_frame
	assert(farm.save_game())
	await scene()
	assert(player.hold_unlocked and player.probe.continuous_enabled)
	assert(farm.blocks.size() == 1 and farm.blocks.has("delivery") and farm.world.gifts.size() == 5 and farm.world.fields.is_empty())
	assert(player.bag.capacity == 150 and market.bonus_percent == 5)
	farm.restart.call_deferred(true)
	await scene_changed
	assert(not current_scene.get_node("Player").probe.continuous_enabled)
	assert(current_scene.world.gifts.is_empty() and current_scene.get_node("Player").wallet.cents == 0)
	print("PASS workshop, blueprint, completed save and new game")
	quit()
