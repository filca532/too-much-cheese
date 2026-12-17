extends "res://ui/shop.gd"

var graph := preload("res://ui/skill_map.gd").new()
var details := rows
var count := Label.new()
var heading: Label
var panel := PanelContainer.new()
var back: Button
var purchase: Button
var feedback: Tween

func bind(farmer: Farmer, overlay: FarmHUD) -> void:
	player = farmer
	hud = overlay
	p = player.progress
	hide()
	layer = 5
	var frame := PanelContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel",style(Geometry.P.CREAM,14))
	var layout := VBoxContainer.new()
	frame.add_child(layout)
	layout.add_theme_constant_override("separation",10)
	var top := line(layout)
	back = button(top,"‹   Atlas",overview)
	heading = label(top,"Atlas de habilidades",27,GOLD)
	top.add_child(count)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.add_theme_color_override("font_color",MUTED)
	top.add_child(balance)
	balance.add_theme_font_size_override("font_size",22)
	balance.add_theme_color_override("font_color",GOLD)
	button(top,"Centrar   ·   C",graph.center)
	button(top,"Cerrar",close)
	var main := line(layout)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(graph)
	graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph.setup(p,player.wallet)
	graph.selected.connect(select)
	graph.entered.connect(enter)
	main.add_child(panel)
	panel.custom_minimum_size.x = 322
	panel.add_theme_stylebox_override("panel",style(Color("#fff9ea"),18))
	panel.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(details)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",10)
	var bottom := line(layout)
	button(bottom,"‹   Anterior   Q",cycle.bind(-1))
	button(bottom,"Siguiente   E   ›",cycle.bind(1))
	var help := label(bottom,"Flechas y Enter   ·   Rueda y arrastre   ·   Esc para volver",15,MUTED)
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help.clip_text = true
	bottom.add_child(notice)
	notice.add_theme_color_override("font_color",GOLD)

func open() -> void:
	if player.modal:
		return
	player.menu(true)
	hud.hide()
	show()
	if not p.errors.is_empty():
		notice.text = "Catálogo inválido · "+p.errors[0]
		panel.hide()
		back.hide()
		return
	graph.atlas = p.TREE.constellations.filter(func(s): return not s.hide_locked or p.unlocked(s))
	graph.focus_star = graph.atlas.front() if graph.atlas else null
	overview()

func overview() -> void:
	notice.text = ""
	graph.view(null)
	refresh()

func enter(s: Resource) -> void:
	if not s or not p.unlocked(s):
		notice.text = "Visita la tienda de herramientas" if s and s.tool_id else "Aún bloqueada"
		return
	notice.text = ""
	graph.view(s)
	refresh()

func cycle(step: int) -> void:
	var all := graph.atlas
	for n in all.size():
		var i := posmod(all.find(graph.focus_star)+step*(n+1),all.size())
		if p.unlocked(all[i]):
			enter(all[i])
			break

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("release_mouse"):
		get_viewport().set_input_as_handled()
		if graph.star:
			overview()
		else:
			close()
		return
	if not visible or not graph.atlas or not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_Q: cycle(-1)
		KEY_E: cycle(1)
		KEY_C: graph.center()
		KEY_LEFT: graph.navigate(Vector2.LEFT)
		KEY_RIGHT: graph.navigate(Vector2.RIGHT)
		KEY_UP: graph.navigate(Vector2.UP)
		KEY_DOWN: graph.navigate(Vector2.DOWN)
		KEY_ENTER, KEY_KP_ENTER:
			if not graph.star:
				enter(graph.focus_star)
			elif graph.current and is_instance_valid(purchase) and not purchase.disabled:
				transact(graph.current)
			else:
				next_skill()
		_: return
	get_viewport().set_input_as_handled()

func next_skill() -> void:
	var best: Upgrade
	for id in graph.star.nodes:
		var u := p.find(id)
		if p.available(u) and (not best or p.price(u) < p.price(best)):
			best = u
	if best:
		select(best)
		graph.center()

func select(u: Upgrade) -> void:
	if not p.stars.has(u.constellation) or not p.unlocked(p.stars[u.constellation]):
		return
	if graph.star != p.stars[u.constellation]:
		enter(p.stars[u.constellation])
	graph.current = u
	notice.text = ""
	refresh()

func detail(value: String, size := 16, color := CREAM) -> void:
	label(details,value,size,color).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func refresh() -> void:
	var s := graph.star
	panel.visible = s != null
	back.visible = panel.visible
	graph.queue_redraw()
	balance.text = hud._money(player.wallet.cents)
	heading.text = s.title if s else "Atlas de habilidades"
	var owned := 0
	var total := 0
	for section in graph.atlas:
		if not s or s == section:
			owned += graph.owned(section)
			total += section.nodes.size()
	count.text = "%d / %d adquiridas" % [owned,total]
	purchase = null
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	if not s:
		return
	var u := graph.current
	var color: Color = s.tint.darkened(.61)
	var known := u and p.shown(u)
	detail(u.category.to_upper() if known else "CONSTELACIÓN",15,color)
	var icon := TextureRect.new()
	details.add_child(icon)
	icon.texture = u.icon if known else s.icon
	icon.self_modulate = color
	icon.custom_minimum_size.y = 68
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not u:
		detail(s.title,24,GOLD)
		detail(s.description,17,MUTED)
		details.add_child(HSeparator.new())
		detail("Elige un nodo para ver su efecto. Los puntos indican rangos y la estrella marca una especialización.")
		detail("Con + puedes comprar. Un candado indica requisitos pendientes.",16,MUTED)
		if s.mastery:
			detail("Dominio conseguido" if p.level(s.mastery) else "Dominio pendiente",16,color)
		button(details,"Próxima mejora",next_skill)
		return
	if not known:
		detail("Sin descubrir",24,GOLD)
		detail("Requiere "+p.lock(u),17,MUTED)
		return
	var ranks: Array = p.tracks[u.track]
	if u.id == s.mastery:
		detail("DOMINIO",14,GOLD)
	if ranks.size() > 1:
		detail("Rango %d de %d" % [ranks.find(u)+1,ranks.size()],15,color)
	detail(u.title,24,GOLD if u.special else CREAM)
	detail(u.description,16,MUTED)
	details.add_child(HSeparator.new())
	var done := p.level(u.id) > 0
	var lock := p.lock(u)
	var price := p.price(u)
	var before := values(null)
	var after := values(u)
	if not done:
		detail("AHORA    →    TRAS LA COMPRA",14,color)
		for key in before:
			if before[key] != after[key]:
				detail(key+"   "+before[key]+" → "+after[key])
	if done:
		detail("Dominio conseguido" if u.id == s.mastery else "Adquirida",17,MINT)
	elif lock:
		detail("Falta · "+lock,16,GOLD)
	elif player.wallet.cents < price:
		detail("Te faltan "+hud._money(price-player.wallet.cents),16,GOLD)
	purchase = button(details,("Adquirida" if done else "Comprar")+"   ·   "+hud._money(price),transact.bind(u))
	purchase.disabled = not p.available(u) or player.wallet.cents < price
	if ranks.size() > 1:
		for rank: Upgrade in ranks:
			if rank != u and p.shown(rank):
				button(details,("Ver   " if p.level(rank.id) else "Siguiente   ")+rank.title,select.bind(rank))

func values(extra: Upgrade) -> Dictionary:
	var s := p.stats(extra,"hands")
	var m := p.modifiers(extra)
	var result := {
		"Capacidad":hud.mass(s.capacity),"Marcha":"%.2f m/s" % s.speed,
		"Carrera":"%.2f m/s" % s.sprint,"Puestos":"%.2f m" % (player.probe.reach+s.counter),
		"Restos":"%.2f m" % s.tool.gather_reach,"Carga completa":"+%d %%" % s.full,
		"Venta":"+%d %%" % s.bonus,"Elaborados":"+%d %%" % s.processed,
		"Descuento":"%d %%" % m.discount_pct}
	var slots := {"hands":"Manos"}
	for section in p.TREE.constellations:
		if section.tool_id:
			slots[section.tool_id] = section.title
	for slot in slots:
		var stats := p.stats(extra,slot)
		var t: HarvestTool = stats.tool
		var name: String = slots[slot]
		if t.power_g:
			result[name] = hud.mass(t.power_g)
			result[name+" · intervalo"] = "%.3f s" % t.interval
			result[name+" · alcance"] = "%.2f m" % t.reach
			result[name+" · radio"] = "%.1f cm" % (t.radius*100)
			if t.pattern == HarvestTool.Pattern.SLICE:
				result["Profundidad"] = "%.1f cm" % (t.radius*t.depth*220)
				result["Anchura"] = "%.1f cm" % (t.radius*t.width*45)
				result["Resistencia"] = "%.2f" % t.resistance_factor
		if t.batch_g:
			result[name+" · lote"] = hud.mass(t.batch_g)
			result[name+" · tiempo"] = "%.3f s" % t.seconds
			result[name+" · marcha"] = "%.0f %%" % (stats.work_move*100)
	return result

func transact(u: Upgrade) -> void:
	if not visible or u != graph.current or u.tool or not graph.star:
		return
	var hidden := graph.skills.filter(func(skill): return not p.shown(skill))
	if p.buy(u,player.wallet):
		player.get_node("Camera/Hands").foley.cue("skill")
		var revealed: Array[String] = []
		for skill in hidden:
			if p.shown(skill):
				revealed.append(skill.id)
		graph.celebrate(revealed)
		notice.text = u.title+"   ·   "+u.description
		if feedback:
			feedback.kill()
		feedback = create_tween()
		feedback.tween_interval(3)
		feedback.tween_callback(func(): notice.text = "")
		refresh()
