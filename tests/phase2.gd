extends SceneTree

func _initialize() -> void:
	change_scene_to_file("res://farm/farm.tscn")
	run.call_deferred()

func frames(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	await scene_changed
	var farmer: Farmer = current_scene.get_node("Player")
	var p := farmer.progress
	var bag := farmer.bag
	var wallet := farmer.wallet
	var stall: SaleStall = current_scene.get_node("Shop")
	var market: Market = current_scene.get_node("Stall/Market")
	var large: CheeseBlock = current_scene.get_node("Large")
	while large.updating():
		OS.delay_msec(2)
		await process_frame
	var power := p.find("power")
	var knife := p.find("knife")
	var grater := p.find("grater")
	assert(not p.buy(power,wallet) and p.shown(knife))
	assert(not p.equip("knife"))
	farmer.position = stall.to_global(Vector3(0,0,2.2))
	farmer.rotation = stall.rotation
	await frames(5)
	assert(farmer.probe.target == stall)
	wallet.credit(p.price(power))
	Input.action_press("interact")
	await frames(3)
	Input.action_release("interact")
	assert(farmer.modal and not farmer.controls_active)
	var panel = current_scene.get_node("HUD")
	assert(not panel.visible)
	var shop
	var tree_ui
	var debug_panel
	for child in current_scene.get_children():
		if child.get_script() == preload("res://ui/skills.gd"):
			tree_ui = child
		if child.get_script() == preload("res://ui/shop.gd"):
			shop = child
		if child.get_script() == load("res://ui/debug.gd"):
			debug_panel = child
	assert(tree_ui.visible and not shop.visible)
	var graph = tree_ui.graph
	tree_ui.enter(p.stars.manual)
	await frames(24)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = graph.global_position + graph.offset + power.position*graph.zoom
	click.pressed = true
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)
	assert(graph.current == power)
	var preview := p.stats(power).tool as HarvestTool
	tree_ui.purchase.pressed.emit()
	assert(farmer.probe.tool.power_g == preview.power_g and wallet.cents == 0)
	assert(p.shown(p.find("reach")) and not p.shown(p.find("expert")))
	wallet.credit(30000000)
	p.record(30000000)
	var cash := wallet.cents
	assert(not p.buy(power,wallet) and not p.buy(p.find("expert"),wallet))
	assert(not p.buy(grater,wallet) and wallet.cents == cash)
	assert(p.buy(p.find("reach"),wallet) and p.shown(p.find("expert")))
	assert(not p.buy(p.find("expert"),wallet))
	tree_ui.select(p.find("expert"))
	assert(tree_ui.purchase.disabled)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/tree.png")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = graph.size*.5
	var old_zoom: float = graph.zoom
	root.push_input(wheel,true)
	assert(graph.zoom > old_zoom)
	var origin: Vector2 = graph.offset
	click.pressed = true
	root.push_input(click,true)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(30,40)
	drag.position = click.position+drag.relative
	root.push_input(drag,true)
	click.pressed = false
	click.position = drag.position
	root.push_input(click,true)
	assert(graph.offset != origin)
	graph.center()
	tree_ui.close()
	stall = current_scene.get_node("Tools")
	farmer.position = stall.to_global(Vector3(0,0,2.2))
	farmer.rotation = stall.rotation
	await frames(5)
	assert(farmer.probe.target == stall)
	Input.action_press("interact")
	await frames(3)
	Input.action_release("interact")
	assert(shop.visible and shop.rows.get_child_count() == 2 and not tree_ui.visible)
	shop.transact(knife)
	assert(p.equipped == "knife" and not p.buy(knife,wallet))
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/shop.png")
	shop.transact(grater)
	assert(p.equipped == "grater" and farmer.probe.tool.power_g == 0)
	shop.close()
	assert(not farmer.modal and panel.visible)
	print("PASS shop and dependencies")
	# Test the original kit here. Advanced chapters are covered by skills.gd.
	var pending := p.TREE.items.filter(func(u): return not p.level(u.id))
	while pending:
		var n_before := pending.size()
		for item in pending.duplicate():
			if p.buy(item,wallet):
				pending.erase(item)
		assert(pending.size() < n_before)
	for u in p.TREE.items:
		var money := wallet.cents
		assert(not p.buy(u,wallet) and wallet.cents == money)
	assert(p.equip("hands"))
	assert(farmer.speed <= p.walk*1.35 and farmer.probe.tool.reach <= 4.2)
	assert(farmer.probe.tool.interval >= .2 and farmer.probe.tool.power_g == 21)
	assert(bag.capacity == 5000 and market.bonus_percent == 12 and market.processed_bonus == 9)
	p.passive = {"power_pct":10}
	p.temporary = {"power_pct":10}
	p.automation = {"power_pct":10}
	assert(p.stats().tool.power_g == 24)
	p.passive.clear()
	p.temporary.clear()
	p.automation.clear()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_2
	key.pressed = true
	root.push_input(key,true)
	assert(p.equipped == "knife")
	var t := farmer.probe.tool
	var start := large.volume.remaining
	var n := large.use(large.to_global(Vector3(.28,.08,.56)),t,bag,wallet)
	assert(n > 0 and n <= t.power_g and start-large.volume.remaining == n and bag.amount(p.RAW) == n)
	bag.deposit(p.RAW,1800-n)
	Input.action_press("process_cheese")
	await frames(30)
	Input.action_release("process_cheese")
	await frames(2)
	assert(bag.amount(p.RAW) == 1800)
	Input.action_press("process_cheese")
	await frames(ceil(2*t.seconds*60)+1)
	Input.action_release("process_cheese")
	assert(bag.amount(t.output) == 2*t.batch_g and bag.grams == 1800)
	assert(p.equip("grater"))
	Input.action_press("process_cheese")
	await frames(ceil(farmer.probe.tool.seconds*60)+1)
	Input.action_release("process_cheese")
	assert(bag.amount(p.RAW) == 1800-2*t.batch_g and bag.amount(t.output) == 2*t.batch_g-farmer.probe.tool.batch_g)
	assert(bag.amount(grater.tool.output) == farmer.probe.tool.batch_g and bag.grams == 1800)
	var before := wallet.cents
	var quoted := market.value(bag)
	assert(quoted > 1800 and market.sell(bag,wallet) == quoted)
	assert(market.sell(bag,wallet) == 0 and wallet.cents == before+quoted)
	print("PASS limits, modifiers, cut, grate and mixed sale")
	debug_panel.open()
	debug_panel.reset()
	assert(farmer.probe.tool.power_g == 1)
	assert(p.levels.is_empty() and not p.earned and wallet.cents == 0 and bag.capacity == 100)
	debug_panel.close()
	print("PASS reset")
	OS.delay_msec(400)
	await frames(5)
	quit()
