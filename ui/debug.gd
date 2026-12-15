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
		metrics.text = hud._money(total)+" / últimos 60 s"

func populate() -> void:
	metrics = label(rows,"",18,GOLD)
	var s := p.stats()
	label(rows,tool_text(s.tool)+"    ·    %.2f m/s    ·    +%d %%    ·    %s / %s" % [s.speed,s.bonus,FarmHUD.mass(player.bag.grams),FarmHUD.mass(s.capacity)])
	var actions := line(rows)
	button(actions,"+ 500 €",func(): player.wallet.credit(50000); p.record(50000); refresh())
	button(actions,"Llenar de bruto",func(): player.bag.deposit(p.RAW,player.bag.free_space()); refresh())
	button(actions,"Reiniciar",reset)
	button(actions,"Simular 30 min",simulate)
	var farm = get_parent()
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

func adjust(u: Upgrade, delta: int) -> void:
	if delta > 0 and not p.available(u):
		notice.text = p.lock(u)
		return
	if delta < 0:
		for child in p.CATALOG:
			if p.level(child.id) and u.id in child.dependencies:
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
	p.hand_grams = 0
	p.levels.clear()
	sales.clear()
	p.equip("hands")
	refresh()
	notice.text = "Economía reiniciada. Los bloques conservan sus cortes."

func simulate() -> void:
	var pid := OS.create_process(OS.get_executable_path(),["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","tests/simulator.gd"])
	notice.text = "Simulación iniciada · tests/progression.json" if pid > 0 else "No se pudo iniciar Godot."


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
