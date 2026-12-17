extends CanvasLayer

const GOLD := Color("#884019")
const CREAM := Geometry.P.INK
const MINT := Geometry.P.PINE
const MUTED := Color("#675544")
var player: Farmer
var hud: FarmHUD
var p: Progression
var title := "Herramientas"
var balance := Label.new()
var notice := Label.new()
var rows := VBoxContainer.new()
var scroll := ScrollContainer.new()

func style(color: Color, padding := 10) -> StyleBoxFlat:
	var box := preload("res://ui/alpine.tres").get_stylebox("panel","Panel").duplicate() as StyleBoxFlat
	box.bg_color = color
	box.set_corner_radius_all(14)
	box.set_content_margin_all(padding)
	return box

func line(parent: Node) -> HBoxContainer:
	var row := HBoxContainer.new()
	parent.add_child(row)
	row.add_theme_constant_override("separation",16)
	return row

func label(parent: Node, value: String, size := 16, color := CREAM) -> Label:
	var item := Label.new()
	parent.add_child(item)
	item.text = value
	item.add_theme_color_override("font_color",color)
	item.add_theme_font_size_override("font_size",size)
	return item

func button(parent: Node, value: String, action: Callable) -> Button:
	var b := Button.new()
	parent.add_child(b)
	b.text = value
	b.pressed.connect(action)
	b.custom_minimum_size = Vector2(150,44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

func bind(farmer: Farmer, overlay: FarmHUD) -> void:
	player = farmer
	hud = overlay
	p = player.progress
	hide()
	layer = 5
	var shade := ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("#302b2688")
	var frame := PanelContainer.new()
	shade.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	frame.add_theme_stylebox_override("panel",style(Geometry.P.CREAM,24))
	var resize := func():
		frame.size = (shade.size-Vector2(36,36)).min(Vector2(948,570) if title == "Herramientas" else Vector2(960,680))
		frame.position = (shade.size-frame.size)*.5
	shade.resized.connect(resize)
	resize.call()
	var body := VBoxContainer.new()
	frame.add_child(body)
	body.add_theme_constant_override("separation",12)
	var header := line(body)
	label(header,title,28,GOLD).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(balance)
	balance.add_theme_stylebox_override("normal",style(Geometry.P.CHEESE,8))
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	balance.custom_minimum_size.x = 130
	balance.add_theme_font_size_override("font_size",22)
	button(header,"Cerrar   ·   Esc",close)
	body.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(rows)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",14)
	body.add_child(notice)
	notice.add_theme_color_override("font_color",GOLD)

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("release_mouse"):
		get_viewport().set_input_as_handled()
		close()

func open() -> void:
	if player.modal:
		return
	player.menu(true)
	hud.hide()
	show()
	scroll.scroll_vertical = 0
	notice.text = "Las compras se aplican al instante. Usa 1, 2 y 3 para cambiar de utensilio."
	refresh()

func close() -> void:
	hide()
	hud.show()
	player.menu(false)

func refresh() -> void:
	balance.text = hud._money(player.wallet.cents)
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	populate()

func tool_text(t: HarvestTool) -> String:
	var value := "%s  ·  %.3f s  ·  %.2f m" % [FarmHUD.mass(t.power_g),t.interval,t.reach] if t.power_g else "Solo procesa"
	if t.batch_g:
		value += "    /    %s en %.2f s    ·    %s/kg" % [FarmHUD.mass(t.batch_g),t.seconds,hud._money(Market.quote({t.output:1000},p.stats().bonus,p.stats().processed))]
	return value

func populate() -> void:
	for u in p.CATALOG:
		if not u.tool or not p.shown(u):
			continue
		var done := p.level(u.id) > 0
		var lock := p.lock(u)
		var price := p.price(u)
		var card := PanelContainer.new()
		rows.add_child(card)
		var row := line(card)
		var icon := TextureRect.new()
		row.add_child(icon)
		icon.texture = u.icon
		if done and p.equipped == u.id:
			icon.pivot_offset = Vector2(54,62)
			icon.create_tween().tween_property(icon,"scale",Vector2.ONE,.32).from(Vector2.ONE*.62).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		icon.self_modulate = Geometry.P.PINE
		icon.custom_minimum_size = Vector2(108,124)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var info := VBoxContainer.new()
		row.add_child(info)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label(info,u.title+"   ·   "+u.category,20,GOLD)
		label(info,u.description,16,CREAM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label(info,tool_text(p.stats(null,u.id).tool).replace("    /    ","\n"),16,MINT)
		label(info,"Requiere "+lock if lock else "Requisitos cumplidos",15,MUTED)
		var actions := VBoxContainer.new()
		row.add_child(actions)
		actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label(actions,"En propiedad" if done else hud._money(price),19,GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var b := button(actions,("En uso" if p.equipped == u.id else "Equipar") if done else "Comprar",transact.bind(u))
		b.disabled = (p.equipped == u.id if done else not p.available(u) or price > player.wallet.cents)

func transact(u: Upgrade) -> void:
	if not visible or not u.tool:
		return
	if p.level(u.id):
		p.equip(u.id)
		notice.text = "En uso   ·   "+u.title
	elif p.buy(u,player.wallet):
		player.get_node("Camera/Hands").foley.cue("tool")
		notice.modulate.a = .3
		create_tween().tween_property(notice,"modulate:a",1.0,.16)
		notice.text = u.title+" equipado   ·   Nueva constelación en el atlas de mejoras"
	refresh()
