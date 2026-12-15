extends "res://ui/shop.gd"

const MAP = preload("res://ui/skill_map.gd")
var graph := MAP.new()
var details := rows
var count := Label.new()
var purchase: Button
var chapters := OptionButton.new()
var sections: Array[Resource] = []

func bind(farmer: Farmer, overlay: FarmHUD) -> void:
	player = farmer
	hud = overlay
	p = player.progress
	hide()
	layer = 5
	add_child(sound)
	sound.stream = Tones.note(740,1480,.36)
	var frame := PanelContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel",style(Geometry.P.CREAM,18))
	var layout := VBoxContainer.new()
	frame.add_child(layout)
	layout.add_theme_constant_override("separation",14)
	var top := line(layout)
	label(top,"Habilidades",30,GOLD)
	top.add_child(count)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.add_theme_color_override("font_color",MUTED)
	top.add_child(balance)
	balance.add_theme_font_size_override("font_size",24)
	balance.add_theme_color_override("font_color",GOLD)
	button(top,"Centrar",graph.center)
	button(top,"Cerrar   ·   Esc",close)
	var main := line(layout)
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(graph)
	graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph.setup(p,player.wallet)
	graph.selected.connect(select)
	sections.append(p.TREE)
	sections.append_array(p.TREE.chapters)
	var panel := PanelContainer.new()
	main.add_child(panel)
	panel.custom_minimum_size.x = 322
	panel.add_theme_stylebox_override("panel",style(Color("#fff9ea"),20))
	panel.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(details)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation",12)
	var bottom := line(layout)
	bottom.add_child(chapters)
	chapters.custom_minimum_size = Vector2(220,44)
	chapters.item_selected.connect(jump_to)
	button(bottom,"Próxima mejora",next_skill)
	var help := label(bottom,"Arrastra para moverte   ·   Rueda para acercar",15,MUTED)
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
	notice.text = ""
	graph.dragging = false
	if not graph.current or not p.shown(graph.current):
		graph.current = null
		for u in graph.skills:
			if p.shown(u) and (not graph.current or p.price(u) < p.price(graph.current)):
				graph.current = u
		graph.center.call_deferred()
	refresh()

func select(u: Upgrade) -> void:
	graph.current = u
	notice.text = ""
	refresh()

func jump_to(index: int) -> void:
	var section: Resource = sections[index]
	var first: Upgrade
	for skill: Upgrade in section.items:
		if skill.tool or not p.shown(skill):
			continue
		if not first:
			first = skill
		if p.available(skill):
			first = skill
			break
	if first:
		select(first)
		graph.center()

func next_skill() -> void:
	var best: Upgrade
	for skill in graph.skills:
		if p.available(skill) and (not best or p.price(skill) < p.price(best)):
			best = skill
	if best:
		select(best)
		graph.center()
	else:
		notice.text = "No hay más habilidades disponibles."

func update_chapters() -> void:
	chapters.clear()
	for i in sections.size():
		var section: Resource = sections[i]
		var total := 0
		var owned := 0
		var unlocked := false
		for skill: Upgrade in section.items:
			if skill.tool:
				continue
			total += 1
			owned += p.level(skill.id)
			unlocked = unlocked or p.shown(skill)
		chapters.add_item("%s   ·   %d/%d" % [section.title,owned,total])
		chapters.set_item_disabled(i,not unlocked)
		if graph.current in section.items:
			chapters.select(i)

func detail(value: String, size := 16, color := CREAM) -> void:
	label(details,value,size,color).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func refresh() -> void:
	update_chapters()
	graph.queue_redraw()
	balance.text = hud._money(player.wallet.cents)
	var acquired := graph.skills.filter(func(skill): return p.level(skill.id) > 0).size()
	count.text = "%d / %d adquiridas" % [acquired,graph.skills.size()]
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	var u := graph.current
	if not u or not p.shown(u):
		detail("Selecciona una habilidad.")
		return
	var color := graph.tint(u).darkened(.54)
	var owned := p.level(u.id) > 0
	var lock := p.lock(u)
	var price := p.price(u)
	detail(u.category.to_upper()+("   /   ESPECIAL" if u.special else ""),15,color)
	var icon := TextureRect.new()
	details.add_child(icon)
	icon.texture = u.icon
	icon.self_modulate = color
	icon.custom_minimum_size.y = 76
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	detail(u.title,25,GOLD if u.special else CREAM)
	detail(u.description,16,MUTED)
	details.add_child(HSeparator.new())
	detail("ACTUAL" if owned else "AHORA    →    TRAS LA COMPRA",14,color)
	var before := values(null)
	var after := values(u)
	for key in before:
		if owned and relevant(u,key):
			detail(key+"   "+before[key])
		elif not owned and before[key] != after[key]:
			detail(key+"\n"+before[key]+"   →   "+after[key])
	details.add_child(HSeparator.new())
	if lock:
		detail("Falta · "+lock,16,GOLD)
	elif not owned and player.wallet.cents < price:
		detail("Te faltan "+hud._money(price-player.wallet.cents),16,GOLD)
	else:
		detail("Adquirida" if owned else "Disponible",16,MINT)
	purchase = button(details,("Precio" if owned else "Comprar")+"   ·   "+hud._money(price),transact.bind(u))
	purchase.disabled = not p.available(u) or player.wallet.cents < price

func relevant(u: Upgrade, key: String) -> bool:
	for mod in u.modifiers:
		if key in FIELDS.get(mod,[]):
			return true
	return false

const FIELDS := {
	"work_move_pct":["Marcha al procesar"], "counter_m":["Alcance de puestos"], "full_pct":["Prima por carga completa"],
	"power_pct":["Manos","Cuchillo"], "radius_pct":["Radio manual"], "depth_pct":["Profundidad del filo"],
	"reach_m":["Alcance manual","Alcance del filo"], "capacity_g":["Capacidad"], "move_pct":["Marcha"],
	"rate_pct":["Intervalo manual","Intervalo del filo"], "cut_pct":["Corte"], "grate_pct":["Rallado"],
	"batch_g":["Lote manual"], "sale_pct":["Bruto","Cortado","Rallado por kg"],
	"processed_pct":["Cortado","Rallado por kg"], "discount_pct":["Descuento"]
}

func values(extra: Upgrade) -> Dictionary:
	var s := p.stats(extra,"hands")
	var h: HarvestTool = s.tool
	var k: HarvestTool = p.stats(extra,"knife").tool
	var g: HarvestTool = p.stats(extra,"grater").tool
	return {
		"Marcha al procesar":"%.0f %%" % (s.work_move*100),
		"Alcance de puestos":"%.2f m" % (player.probe.reach+s.counter),
		"Prima por carga completa":"+%d %%" % s.full,
		"Manos":hud.mass(h.power_g),"Cuchillo":hud.mass(k.power_g),
		"Radio manual":"%.1f cm" % (h.radius*100),"Profundidad del filo":"%.1f cm" % (k.radius*k.depth*220),
		"Alcance manual":"%.2f m" % h.reach,"Alcance del filo":"%.2f m" % k.reach,
		"Capacidad":hud.mass(s.capacity),"Marcha":"%.2f m/s" % s.speed,
		"Intervalo manual":"%.3f s" % h.interval,"Intervalo del filo":"%.3f s" % k.interval,
		"Corte":"%.3f s" % k.seconds,"Rallado":"%.3f s" % g.seconds,"Lote manual":hud.mass(k.batch_g),
		"Bruto":hud._money(Market.quote({p.RAW:1000},s.bonus,s.processed))+"/kg",
		"Cortado":hud._money(Market.quote({k.output:1000},s.bonus,s.processed))+"/kg",
		"Rallado por kg":hud._money(Market.quote({g.output:1000},s.bonus,s.processed)),
		"Descuento":"%d %%" % p.modifiers(extra).discount_pct
	}

func transact(u: Upgrade) -> void:
	if not visible or u != graph.current or u.tool:
		return
	var hidden := graph.skills.filter(func(skill): return not p.shown(skill))
	if p.buy(u,player.wallet):
		sound.play()
		var revealed: Array[String] = []
		for skill in hidden:
			if p.shown(skill):
				revealed.append(skill.id)
		graph.celebrate(revealed)
		notice.text = "¡Habilidad adquirida!   ·   "+u.title
		refresh()
