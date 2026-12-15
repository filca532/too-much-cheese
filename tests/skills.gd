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
	p.practice(10)
	assert(p.stats().tool.power_g == 2)
	p.practice(90)
	assert(p.stats().tool.power_g == 10)
	assert(panel.graph.skills.size() == 96)
	assert(not p.shown(p.find("prado_grip")))
	var initial := {}
	for u in p.TREE.items:
		initial[u.id] = p.price(u)
	wallet.credit(200000000)
	for u in p.TREE.items:
		assert(p.price(u) == initial[u.id] or u.tool)
		assert(p.buy(u,wallet))
	assert(p.equip("hands"))
	assert(player.bag.capacity == 5000 and p.stats().full == 0)
	panel.open()
	await process_frame
	await process_frame
	for index in p.TREE.chapters.size():
		var chapter: Resource = p.TREE.chapters[index]
		assert(not panel.chapters.is_item_disabled(index+1))
		if index+2 < panel.chapters.item_count:
			assert(panel.chapters.is_item_disabled(index+2))
		panel.jump_to(index+1)
		assert(panel.graph.current == chapter.items.front())
		assert(not p.buy(chapter.items.back(),wallet))
		for skill: Upgrade in chapter.items:
			assert(p.available(skill))
			panel.select(skill)
			var before := panel.values(null)
			var preview := panel.values(skill)
			assert(before != preview,skill.id)
			var money := wallet.cents
			panel.transact(skill)
			assert(wallet.cents == money-skill.base_cents)
			assert(not p.buy(skill,wallet) and panel.values(null) == preview)
		panel.next_skill()
		if index == 0 and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/chapters.png")
	panel.close()
	assert(player.bag.capacity == 20000)
	assert(is_equal_approx(player.probe.counter_bonus,1.25))
	assert(is_equal_approx(player.work_move,1.0))
	assert(p.stats().full == 30)
	market.full_bonus = p.stats().full
	player.bag.deposit(p.RAW,19999)
	assert(market.value(player.bag) == 19999)
	player.bag.deposit(p.RAW,1)
	assert(market.value(player.bag) == 26000)
	assert(market.sell(player.bag,wallet) == 26000)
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
	print("PASS 96 skills, prerequisites, chapter navigation, previews, full delivery and mobile processing")
	OS.delay_msec(400)
	quit()
