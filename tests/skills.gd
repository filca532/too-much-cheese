extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var player: Farmer = preload("res://player/player.tscn").instantiate()
	var market := Market.new()
	var hud := FarmHUD.new()
	var panel := preload("res://ui/skills.gd").new()
	for node in [player,market,hud,panel]:
		root.add_child(node)
	hud.bind(player,market)
	panel.bind(player,hud)
	var p := player.progress
	var wallet := player.wallet
	assert(p.errors.is_empty())
	assert(p.stats().tool.power_g == 1)
	assert(panel.graph.skills.size() == 117)
	assert(not p.shown(p.find("prado_grip")))
	wallet.credit(16000)
	panel.open()
	await capture("atlas")
	assert(panel.graph.atlas.size() == 6 and not panel.graph.star)
	for id in ["edge","grate","depth"]:
		assert(not p.buy(p.find(id),wallet))
	panel.enter(p.stars.knife)
	assert(not panel.graph.star)
	key(KEY_ENTER)
	assert(panel.graph.star == p.stars.manual)
	key(KEY_LEFT)
	assert(panel.graph.current == p.find("power"))
	await capture("manual")
	key(KEY_ENTER)
	assert(p.level("power"))
	assert(panel.graph.current == p.find("prado_grip"))
	assert(panel.purchase.disabled and not p.level("prado_grip"))
	key(KEY_ESCAPE)
	assert(not panel.graph.star and panel.visible)
	assert(p.stats(null,"knife").tool.power_g == 40)
	assert(p.buy(p.find("knife"),wallet))
	assert(p.unlocked(p.stars.knife) and not p.unlocked(p.stars.grater))
	panel.select(p.find("edge"))
	panel.transact(p.find("edge"))
	assert(p.stats(null,"hands").tool.power_g == 2)
	assert(p.stats(null,"knife").tool.power_g == 44)
	assert(p.buy(p.find("press"),wallet))
	assert(p.stats(null,"hands").tool.power_g == 5)
	panel.select(p.find("wide"))
	await capture("knife")
	wallet.credit(200000000)
	assert(p.buy(p.find("grater"),wallet))
	panel.cycle(1)
	assert(panel.graph.star == p.stars.grater)
	panel.select(p.find("hopper"))
	panel.transact(p.find("hopper"))
	assert(p.stats(null,"grater").tool.batch_g == 300 and p.stats(null,"knife").tool.batch_g == 200)
	for star in panel.graph.atlas:
		panel.enter(star)
		assert(panel.graph.roots(star).size() in range(6,13))
		var pending: Array = star.nodes.filter(func(id): return not p.level(id))
		while pending:
			var n := pending.size()
			for id in pending.duplicate():
				var skill := p.find(id)
				if not p.available(skill):
					continue
				panel.select(skill)
				var before := panel.values(null)
				var preview := panel.values(skill)
				assert(before != preview,skill.id)
				var money := wallet.cents
				panel.transact(skill)
				assert(panel.graph.current == panel.graph.active(skill))
				assert(wallet.cents == money-skill.base_cents)
				assert(not p.buy(skill,wallet) and panel.values(null) == preview)
				pending.erase(id)
			assert(n > pending.size())
		assert(panel.graph.owned(star) == star.nodes.size())
		await process_frame
	panel.close()
	assert(player.bag.capacity == 20000)
	assert(is_equal_approx(player.probe.counter_bonus,2.0))
	assert(is_equal_approx(player.work_move,1.0))
	assert(p.stats().full == 19)
	market.full_bonus = p.stats().full
	player.bag.deposit(p.RAW,19999)
	assert(market.value(player.bag) == 19999)
	player.bag.deposit(p.RAW,1)
	assert(market.value(player.bag) == 23800)
	assert(market.sell(player.bag,wallet) == 23800)
	assert(p.equip("knife"))
	player.bag.deposit(p.RAW,2000)
	Input.action_press("forward")
	Input.action_press("process_cheese")
	for i in 12:
		await physics_frame
	assert(player.position.z < 0 and player.processing > 0)
	Input.action_release("forward")
	Input.action_release("process_cheese")
	await physics_frame
	print("PASS 117 skills, prerequisites, atlas navigation, previews, full delivery and mobile processing")
	OS.delay_msec(400)
	quit()

func capture(file: String) -> void:
	for i in 20:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/"+file+".png")

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)
