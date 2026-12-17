extends "res://ui/shop.gd"
const D = preload("res://data/world.gd")
var confirm := ""
var options := false
const LABELS := {"bob":"Balanceo al andar","shake":"Sacudida al extraer","motion":"Movimiento de herramientas","particles":"Partículas","effects":"Efectos de sonido","ambient":"Ambiente","mouse":"Sensibilidad del ratón"}

func preferences() -> void:
	for key in LABELS:
		var row := line(rows)
		var caption := label(row,LABELS[key])
		caption.custom_minimum_size.x = 280
		var bar := HSlider.new()
		row.add_child(bar)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.min_value = .1 if key == "mouse" else 0
		bar.max_value = 2 if key == "mouse" else 1
		bar.step = .05
		bar.value = player.settings[key]
		var percent := label(row,"%d %%" % roundi(bar.value*100))
		percent.custom_minimum_size.x = 70
		bar.value_changed.connect(func(value):
			player.settings[key] = value
			percent.text = "%d %%" % roundi(value*100)
			player.apply_settings())
	var hold := CheckBox.new()
	rows.add_child(hold)
	hold.text = "Extraer continuamente al mantener pulsado"
	hold.disabled = not player.hold_unlocked
	if hold.disabled:
		hold.text += "   ·   Completa el Cheddar del Henil"
	hold.button_pressed = player.probe.continuous_enabled
	hold.toggled.connect(func(on): player.settings.hold = on; player.apply_settings())

func close() -> void:
	if options:
		player.apply_settings(true)
	options = false
	super.close()

func bind(farmer: Farmer, overlay: FarmHUD) -> void:
	title = "Diario del Quesero"
	super.bind(farmer,overlay)

func open() -> void:
	confirm = ""
	super.open()
	notice.text = get_parent().store.message if get_parent().store.message else "J   ·   Volver a la granja"

func meter(parent: Node, fraction: float) -> void:
	var bar := ProgressBar.new()
	parent.add_child(bar)
	bar.show_percentage = false
	bar.custom_minimum_size.y = 9
	bar.add_theme_stylebox_override("background",style(Color("#ddcdb0"),0))
	bar.add_theme_stylebox_override("fill",style(MINT,0))
	bar.value = fraction*100

func populate() -> void:
	var w = get_parent().world
	var controls := line(rows)
	button(controls,"Diario" if options else "Ajustes",func():
		if options:
			player.apply_settings(true)
		options = not options
		refresh())
	if options:
		preferences()
		return
	button(controls,"Guardar",action.bind("Guardar"))
	button(controls,"Recargar",action.bind("Recargar"))
	button(controls,"Partida nueva",action.bind("Partida nueva"))
	label(controls,"Extraído   "+FarmHUD.mass(w.extracted),19,MINT)
	for zone in D.ZONES:
		var z: Dictionary = D.ZONES[zone]
		if not w.opened.has(zone):
			if z.scene:
				access(rows,zone,z.requires,zone)
			label(rows,"◇    "+z.name+"    ·    "+(w.reason(z.requires,zone) if z.scene else z.description),19,MUTED)
			continue
		if zone in D.ZONES[w.active].links and z.scene:
			button(rows,"Viajar a "+z.name,func(): get_parent().travel.call_deferred(zone))
		label(rows,"%s    /    %d %%    ·    %s" % [z.name,w.progress(zone)*100,z.description],21,GOLD)
		meter(rows,w.progress(zone))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation",12)
		grid.add_theme_constant_override("v_separation",12)
		rows.add_child(grid)
		for id in w.blocks(zone):
			var b: Dictionary = D.BLOCKS[id]
			var gift: Dictionary = D.GIFTS[b.passive]
			var known: bool = w.opened.has(id)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(card)
			card.add_theme_stylebox_override("panel",style(Color("#fff9e9") if known else Color("#eadbc1")))
			var row := line(card)
			var icon := TextureRect.new()
			row.add_child(icon)
			icon.texture = load("res://data/icons/"+gift.icon+".svg")
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.custom_minimum_size.x = 52
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.self_modulate = MINT if w.gifts.has(b.passive) else MUTED
			var body := VBoxContainer.new()
			row.add_child(body)
			body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label(body,b.name+"   ·   "+(D.KINDS[b.kind].name if known else "¿?"),19,GOLD)
			label(body,w.state(id)+"   ·   "+(FarmHUD.mass(w.left[id]) if known else w.reason(b.requires,zone)),15,MUTED)
			if not known:
				access(body,id,b.requires,zone)
			meter(body,1.0-float(w.left[id])/D.mass(id,w.legacy))
			label(body,("✓  " if w.gifts.has(b.passive) else "◇  ")+gift.name+"   "+gift.effect,14,MINT)
		label(rows,("✓  " if w.rewards.has(z.reward) else "100 %   ·   ")+z.prize,17,GOLD)
		if zone == "farm":
			if w.rewards.has("blueprint"):
				var reserve: int = D.DELIVERY_COUNT*D.DELIVERY_MASS-w.delivered_g
				label(rows,"Pedidos detrás del Molino   ·   "+FarmHUD.mass(reserve)+" pendientes",17,GOLD)
			label(rows,"Taller del poblado   ·   "+("Abierto" if w.rewards.has("workshop") else w.reason(D.WORKSHOP,zone)),17,MINT)
	var contents := player.bag.contents()
	for item in contents:
		label(rows,"%s   ·   %s   ·   %s" % [D.KINDS.get(str(item.variety),{"name":"Alpino"}).name,item.processing,FarmHUD.mass(contents[item])])

func access(parent: Node, id: String, rule: Dictionary, zone: String) -> void:
	var w = get_parent().world
	if rule.has("cents") and not w.reason(rule,zone):
		var pay := button(parent,"Acceder · "+hud._money(rule.cents),func(): w.pay(id,player.wallet); refresh())
		pay.disabled = player.wallet.cents < rule.cents

func action(verb: String) -> void:
	var farm = get_parent()
	if confirm != verb and (verb != "Guardar" or farm.store.protected):
		confirm = verb
		notice.text = "Pulsa «"+verb+"» otra vez para confirmar. Se sustituirá el progreso actual."
		return
	confirm = ""
	if verb == "Guardar":
		if farm.save_game(true):
			farm.store.message = ""
			notice.text = "Partida guardada"
		else:
			notice.text = "Error al guardar"
	elif verb == "Recargar" and not FileAccess.file_exists(farm.store.path) and not FileAccess.file_exists(farm.store.path+".bak"):
		notice.text = "Todavía no hay partida guardada"
	else:
		farm.restart.call_deferred(verb == "Partida nueva")
