extends SceneTree

const Sale = preload("res://systems/sale.gd")
const D = preload("res://data/world.gd")

func _initialize() -> void:
	change_scene_to_file("res://farm/farm.tscn")
	run.call_deferred()

func run() -> void:
	await scene_changed
	var farm = current_scene
	var player: Farmer = farm.get_node("Player")
	var stall: SaleStall = farm.get_node("Stall")
	var hud: FarmHUD = farm.get_node("HUD")
	var fx = farm.feedback
	fx.set_process(false)
	player.position = stall.to_global(Vector3(0,0,2.15))
	player.rotation = stall.rotation
	var receipts := []
	stall.market.completed.connect(func(sale): receipts.append(sale))
	var raw := D.product("cheddar",Progression.RAW)
	var cut := D.product("gouda",farm.store.STAGES[1])
	var grated := D.product("parmesan",farm.store.STAGES[2])
	for i in 5:
		var g: int = [100,200,500,800,1000][i]
		assert(fx.profile.tier(g,g,100,0,0) == i)
	assert(fx.profile.tier(1000,1000,5000,1000000,0) < 2)
	assert(fx.profile.tier(5000,34000,5000,1000000,1) == 4)
	assert(hud._money(125000000) == "1.250.000,00 €")
	player.bag.deposit(raw,30)
	player.bag.deposit(cut,30)
	player.bag.deposit(grated,40)
	stall.market.bonus_percent = 10
	stall.market.processed_bonus = 20
	stall.market.full_bonus = 15
	var expected := stall.market.value(player.bag)
	assert(stall.use(Vector3.ZERO,null,player.bag,player.wallet) == expected)
	assert(stall.market.sell(player.bag,player.wallet) == 0)
	assert(receipts.size() == 1 and receipts[0].items.size() == 3 and receipts[0].grams == 100)
	assert(receipts[0].balance == expected and player.wallet.best_sale == expected and not fx.active.record)
	assert(player.wallet.spend(10))
	fx._process(2)
	assert(hud._cash.text == hud._money(expected-10) and fx.reward.shown == expected)
	player.bag.deposit(grated,100)
	var best := stall.market.sell(player.bag,player.wallet)
	assert(fx.active.record and best == player.wallet.best_sale and receipts[1].id != receipts[0].id)
	fx._process(2)
	fx.receive(Sale.new({raw:100},best+1,0,Sale.Origin.MANUAL,stall.global_position,best))
	assert(not fx.active.record)
	fx._process(2)
	for i in 20:
		player.bag.deposit(grated,100)
		stall.market.sell(player.bag,player.wallet,Sale.Origin.MOUSE)
	assert(not fx.active and fx.auto_cents == best*20 and player.wallet.best_sale == best)
	fx._process(2.1)
	assert(fx.auto_cents == 0 and fx.reward.automatic.visible)
	print("PASS tiers, mixed sale, spend, record, automatic aggregation")
	var old: Dictionary = farm.store.snapshot(player,farm.world)
	old.erase("best_sale")
	assert(farm.store.validate(old,player,farm.world) and old.best_sale == 0)
	farm.store.path = "user://sales-%d.sav" % Time.get_ticks_usec()
	assert(farm.store.write(player,farm.world))
	player.wallet.best_sale = 0
	assert(farm.store.load_game(player,farm.world) and player.wallet.best_sale == best)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(farm.store.path))
	print("PASS legacy and record save/load")
	for node in farm.get_children():
		if node.get_script() == load("res://ui/debug.gd"):
			node.open()
			node.close()
	var balance := player.wallet.cents
	var earned := player.progress.earned
	var nodes := get_node_count()
	fx.preview(grated,100000000,125000000,20,true)
	for i in 360:
		fx._process(1.0/60)
	assert(not fx.active and not fx.pending and fx.repeats == 0)
	assert(player.wallet.cents == balance and player.progress.earned == earned and player.bag.grams == 0)
	assert(player.wallet.best_sale == best and get_node_count() == nodes)
	assert(fx.audio.voices.size() == 6 and fx.flow.pieces.size() == 52)
	for product in [raw,cut,grated]:
		fx.preview(product,100,100,1,false)
		fx._process(.01)
		assert(fx.flow.pieces[0].mesh == fx.flow.shapes[str(product.processing)])
		fx._process(2)
	var sale := Sale.new({raw:100000000},125000000,0,Sale.Origin.MANUAL,stall.global_position,1)
	var start := Time.get_ticks_usec()
	for i in 1000:
		fx.receive(sale)
	for i in 220:
		fx._process(1.0/60)
	var us := Time.get_ticks_usec()-start
	assert(fx.reward.shown == sale.cents*999 and not fx.active and not fx.pending)
	assert(get_node_count() == nodes and fx.flow.pieces.all(func(part): return not part.visible))
	print("PASS 1000 x 100 t + 220 steps: ",us," us, nodes ",nodes," -> ",get_node_count())
	if DisplayServer.get_name() != "headless":
		fx.reward._process(2)
		for i in 45:
			await process_frame
		fx.receive(sale)
		fx._process(.76)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/sale-preview.png")
		if "--benchmark" in OS.get_cmdline_user_args():
			fx._process(2)
			for busy in [false,true]:
				var frames := []
				for i in 180:
					var before := Time.get_ticks_usec()
					if busy:
						fx.receive(sale)
						fx._process(1.0/60)
					await process_frame
					frames.append(Time.get_ticks_usec()-before)
				frames.sort()
				print("Rendered busy=",busy," median ",frames[90]," us p95 ",frames[170]," us")
			fx._process(2)
			fx._process(2)
			await create_timer(.5).timeout
		if "--sound" in OS.get_cmdline_user_args():
			await sound_demo(fx, [raw,cut,grated])
		unload_current_scene()
		await create_timer(.2).timeout
	quit()

func sound_demo(fx, products: Array) -> void:
	# Record only the game's sale voices, excluding music and environment.
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"SaleDemo")
	for voice in fx.audio.voices:
		voice.bus = "SaleDemo"
	var recorder := AudioEffectRecord.new()
	recorder.format = AudioStreamWAV.FORMAT_16_BITS
	AudioServer.add_bus_effect(bus,recorder)
	recorder.set_recording_active(true)
	fx.set_process(true)
	for i in 3:
		fx.preview(products[i],[100,500,100000000][i],[100,1250,125000000][i],1,i == 2)
		await process_frame
		await process_frame
		while fx.active:
			await process_frame
		await create_timer(.48).timeout
	recorder.set_recording_active(false)
	var wav := recorder.get_recording()
	var bytes := wav.data
	var peak := 0
	for i in range(0,bytes.size(),2):
		peak = maxi(peak,absi(bytes.decode_s16(i)))
	print("Sale demo peak ",peak," / 32768, duration ",wav.get_length())
	assert(peak > 0 and peak < 32767)
	assert(wav.save_to_wav("res://.godot/sale-demo.wav") == OK)
	AudioServer.remove_bus(bus)
