extends "res://ui/shop.gd"

var sales := []
var metrics: Label

func bind(farmer: Farmer, overlay: FarmHUD) -> void:
	title = "Desarrollo"
	super.bind(farmer,overlay)

func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		if visible:
			close()
		else:
			open()
	else:
		super._input(event)

func record(cents: int) -> void:
	sales.append([Time.get_ticks_msec(), cents])

func _process(_delta: float) -> void:
	if visible and is_instance_valid(metrics):
		var now := Time.get_ticks_msec()
		while sales and now-sales[0][0] >= 60000:
			sales.pop_front()
		var total := 0
		for sale in sales:
			total += sale[1]
		metrics.text = hud._money(total)+" / últimos 60 s    ·    %d FPS    ·    %.2f ms física    ·    %d nodos" % [Engine.get_frames_per_second(),Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]

func populate() -> void:
	metrics = label(rows,"",18,GOLD)
	var s := p.stats()
	label(rows,tool_text(s.tool)+"    ·    %.2f m/s    ·    +%d %%    ·    %s / %s" % [s.speed,s.bonus,FarmHUD.mass(player.bag.grams),FarmHUD.mass(s.capacity)])
	var actions := line(rows)
	button(actions,"+ 500 €",func(): player.wallet.credit(50000); p.record(50000); refresh())
	button(actions,"Llenar de bruto",func(): player.bag.deposit(p.RAW,player.bag.free_space()); refresh())
	button(actions,"Reiniciar",reset)
	button(actions,"Simular granja",simulate)
	var farm = get_parent()
	sale_controls()
	var tuning := line(rows)
	label(tuning,"Sesión")
	for key in ["power_pct","capacity_g","rate_pct","precios","impacto"]:
		var control := SpinBox.new()
		tuning.add_child(control)
		control.max_value = 5000 if key == "capacity_g" else 300
		control.min_value = 5 if key == "precios" else 0
		control.step = 50 if key == "capacity_g" else 5
		control.prefix = {"power_pct":"F %","rate_pct":"Hz %","capacity_g":"+g","precios":"€ %","impacto":"Golpe %"}[key]
		control.value = p.dev_prices*100 if key == "precios" else player.impact*100 if key == "impacto" else p.temporary.get(key,0)
		control.value_changed.connect(func(value):
			if key == "precios":
				p.dev_prices = value*.01
			elif key == "impacto":
				player.impact = value*.01
			else:
				var previous: float = p.temporary.get(key,0)
				p.temporary[key] = value
				if p.stats().capacity < player.bag.grams:
					p.temporary[key] = previous
					control.set_value_no_signal(previous)
					return
				p.updated.emit()
			notice.text = tool_text(p.stats().tool)+"   ·   "+str(p.temporary))
	var sounds := line(rows)
	var audio = player.get_node("Camera/Hands").foley
	for kind in farm.D.KINDS:
		button(sounds,farm.D.KINDS[kind].name,func(): audio.strike(player.probe.tool,kind,player.camera.global_position,35))
	button(sounds,"Migas",func(): player.settings.particles = 0.0 if player.settings.particles else 1.0)
	button(sounds,"Cámara",func(): player.settings.shake = 0.0 if player.settings.shake else .55)
	var w = farm.world
	var files = farm.store
	label(rows,"Archivo %d B    ·    Escritura %.2f ms    ·    Lectura %.2f ms" % [files.size,files.save_ms,files.load_ms])
	var controls := line(rows)
	button(controls,"Guardar",func(): farm.save_game(); refresh())
	button(controls,"Recargar",func(): farm.restart.call_deferred(false))
	button(controls,"Nueva partida",func(): close(); farm.journal.open(); farm.journal.action("Partida nueva"))
	label(rows,str(p.modifiers()),14).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(rows,"Premios   ·   "+str(w.rewards))
	for zone in w.D.ZONES:
		var region := line(rows)
		label(region,w.D.ZONES[zone].name+"   %d %%" % (w.progress(zone)*100))
		button(region,"Abrir zona",unlock.bind(zone))
		for id in w.blocks(zone):
			var row := line(rows)
			label(row,"%s · %s · %s" % [id,w.state(id),FarmHUD.mass(w.left[id])]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button(row,"Abrir",unlock.bind(id))
			button(row,"Completar",finish.bind(id))
			button(row,"Pasiva",gift.bind(id))
	for u in p.CATALOG:
		var row := line(rows)
		label(row,"%s   ·   %d/%d" % [u.title,p.level(u.id),1]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button(row,"−",adjust.bind(u,-1))
		button(row,"Desbloquear" if u.tool else "+",adjust.bind(u,1))

func sale_controls() -> void:
	var farm = get_parent()
	var weights := [100,500,1000,5000,25000,100000,1000000,10000000,100000000]
	label(rows,"Ensayo de venta   ·   Récord real "+hud._money(player.wallet.best_sale))
	var row := line(rows)
	var weight := OptionButton.new()
	var kind := OptionButton.new()
	var stage := OptionButton.new()
	for n in weights:
		weight.add_item(FarmHUD.mass(n))
	for key in farm.D.KINDS:
		kind.add_item(farm.D.KINDS[key].name)
	for product in farm.store.STAGES:
		stage.add_item(product.processing)
	var price := SpinBox.new()
	price.prefix = "€"
	price.max_value = 1000000000
	price.step = .01
	price.value = 1
	var record := CheckBox.new()
	record.text = "Récord"
	for control in [weight,kind,stage,price,record]:
		row.add_child(control)
	var play_sample := func(times: int):
		var product: CheeseProduct = farm.D.product(farm.D.KINDS.keys()[kind.selected],farm.store.STAGES[stage.selected])
		close()
		farm.feedback.preview(product,weights[weight.selected],roundi(price.value*100),times,record.button_pressed)
	var actions := line(rows)
	button(actions,"Probar",play_sample.bind(1))
	button(actions,"× 20",play_sample.bind(20))
	var result := label(actions,"")
	var update := func(_value = 0):
		var tier: int = farm.sale_profile.tier(weights[weight.selected],roundi(price.value*100),
			player.bag.capacity,p.earned,0.0 if stage.selected == 0 else 1.0)
		result.text = "Solo efectos   ·   Venta "+["pequeña","normal","grande","masiva","extraordinaria"][tier]
	weight.item_selected.connect(update)
	stage.item_selected.connect(update)
	price.value_changed.connect(update)
	update.call()

func adjust(u: Upgrade, delta: int) -> void:
	if delta > 0 and not p.available(u):
		notice.text = p.lock(u)
		return
	if delta < 0:
		for child in p.CATALOG:
			if p.level(child.id) and (u.id in child.dependencies or (u.tool and not child.tool and p.stars[child.constellation].tool_id == u.id)):
				notice.text = "Retira antes "+child.title
				return
	var old := p.level(u.id)
	p.levels[u.id] = clampi(old+delta,0,1)
	if p.stats().capacity < player.bag.grams:
		p.levels[u.id] = old
		notice.text = "Vacía primero la mochila."
	if u.tool:
		p.equipped = u.id if p.level(u.id) else "hands"
	p.updated.emit()
	refresh()

func reset() -> void:
	player.bag.take_all()
	player.wallet.spend(player.wallet.cents)
	p.earned = 0
	player.wallet.best_sale = 0
	p.levels.clear()
	p.temporary.clear()
	p.dev_prices = 1.0
	player.impact = 1.0
	sales.clear()
	p.equip("hands")
	refresh()
	notice.text = "Economía reiniciada. Los bloques conservan sus cortes."

func simulate() -> void:
	var pid := OS.create_process(OS.get_executable_path(),["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","tests/simulator.gd","--","--audit","--farm-only"])
	notice.text = "Simulación iniciada · tests/atlas.json" if pid > 0 else "No se pudo iniciar Godot."


func unlock(id: String) -> void:
	get_parent().world.unlock(id)
	refresh()

func finish(id: String) -> void:
	var w = get_parent().world
	w.unlock(id)
	w.remove(id,w.left[id])
	refresh()

func gift(id: String) -> void:
	var w = get_parent().world
	w.grant(w.D.BLOCKS[id].passive)
	refresh()
