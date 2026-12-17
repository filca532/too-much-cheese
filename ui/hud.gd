class_name FarmHUD
extends CanvasLayer

const CREAM := Geometry.P.CREAM
const GOLD := Geometry.P.CHEESE
const INK := Geometry.P.INK
@onready var _cash := Label.new()
@onready var _weight := Label.new()
@onready var _bar := ProgressBar.new()
@onready var _prompt := Label.new()
@onready var _progress := Label.new()
@onready var _notice := Label.new()
@onready var _full := Label.new()
@onready var _info := Label.new()
@onready var _slots := Label.new()
@onready var _stock := Label.new()
var _player: Farmer
var _target: InteractionTarget
var _bag: Inventory
var _fade: Tween
var _meter := ProgressBar.new()
var _guide := Label.new()
const D = preload("res://data/world.gd")

func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if color == CREAM:
		style = preload("res://ui/alpine.tres").get_stylebox("panel","Panel").duplicate()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style

func _label(parent: Node, label: Label, rect: Rect2, size: int, color: Color, center: bool = false) -> void:
	parent.add_child(label)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		label.set_anchors_preset(Control.PRESET_CENTER)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", INK)
		label.add_theme_constant_override("outline_size", 7)
	label.offset_left = rect.position.x
	label.offset_top = rect.position.y
	label.offset_right = rect.end.x
	label.offset_bottom = rect.end.y

func _ready() -> void:
	var diary := Label.new()
	_label(self,diary,Rect2(0,0,158,36),16,INK)
	diary.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	diary.position = Vector2(get_viewport().get_visible_rect().size.x-182,24)
	diary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diary.add_theme_stylebox_override("normal",_style(CREAM,10))
	diary.text = "J   ·   Diario"
	_label(self,_guide,Rect2(-300,117,600,34),18,CREAM,true)
	add_child(_meter)
	_meter.set_anchors_preset(Control.PRESET_CENTER)
	_meter.offset_left = -158
	_meter.offset_right = 158
	_meter.offset_top = 95
	_meter.offset_bottom = 103
	_meter.show_percentage = false
	_meter.add_theme_stylebox_override("background",_style(INK,4))
	_meter.add_theme_stylebox_override("fill",_style(GOLD,4))
	_meter.hide()
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.position = Vector2(24,24)
	panel.draw.connect(func():
		var c := Vector2(36,31)
		panel.draw_circle(c,17,INK)
		panel.draw_circle(c,15,GOLD)
		panel.draw_arc(c,11,0,TAU,32,Geometry.P.OCHRE,2,true)
		panel.draw_string(panel.get_theme_default_font(),c+Vector2(-5,6),"€",HORIZONTAL_ALIGNMENT_LEFT,-1,16,INK)
	)
	panel.size = Vector2(262,116)
	panel.add_theme_stylebox_override("panel", _style(CREAM,18))
	_label(panel,_cash,Rect2(62,9,184,40),26,INK)
	_label(panel,_weight,Rect2(18,51,230,28),16,INK)
	panel.add_child(_bar)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.position = Vector2(18,87)
	_bar.custom_minimum_size.y = 10
	_bar.show_percentage = false
	_bar.add_theme_font_size_override("font_size",1)
	_bar.add_theme_stylebox_override("background",_style(Color("#d4c2a4"),5))
	_bar.add_theme_stylebox_override("fill",_style(GOLD,5))
	_bar.size = Vector2(226,12)
	var dot := Panel.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dot)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -5
	dot.offset_top = -5
	dot.offset_right = 5
	dot.offset_bottom = 5
	var ring := _style(Color.WHITE,5)
	ring.set_border_width_all(2)
	ring.border_color = Color("#13241ccc")
	dot.add_theme_stylebox_override("panel",ring)
	_label(self,_prompt,Rect2(-235,32,470,32),19,CREAM,true)
	_label(self,_progress,Rect2(-335,63,670,28),16,GOLD,true)
	_label(self,_notice,Rect2(-240,-87,480,38),24,GOLD,true)
	_label(self,_full,Rect2(-290,-137,580,36),19,CREAM,true)
	_full.text = "Mochila llena   ·   Ve al puesto de venta"
	_label(self,_info,Rect2(24,148,420,34),16,CREAM)
	_info.add_theme_stylebox_override("normal",_style(CREAM,8))
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.hide()
	for label in [_slots,_stock]:
		add_child(label)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color",INK)
		label.add_theme_stylebox_override("normal",_style(CREAM,12))
		label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		label.offset_left = -290
		label.offset_right = 290
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_slots.offset_left = -228
	_slots.offset_right = 228
	_slots.offset_top = -58
	_slots.offset_bottom = -18
	_stock.offset_top = -101
	_stock.offset_bottom = -64

func _input(event: InputEvent) -> void:
	if OS.is_debug_build() and event.is_action_pressed(&"input_info") and not _player.modal:
		_info.visible = not _info.visible

func _process(_delta: float) -> void:
	if not _player:
		return
	var t := _player.probe.tool
	var action := "Mantén clic" if _player.probe.continuous_enabled else "Clic"
	if t.batch_g > 0 and not _bag.amount(t.source):
		_stock.text = "Necesitas queso cortado   ·   2 para cortar" if not t.power_g else action+" para extraer queso bruto"
	elif t.batch_g > 0:
		_stock.text = "Mantén R   ·   %s → %s   ·   %d %% " % [t.source.processing,t.output.processing,100*_player.processing/t.seconds]
	else:
		var hint := action+" para extraer   ·   E en los puestos"
		if _bag.free_space() > 0 and not (_target is SaleStall):
			if not _player.hold_unlocked:
				hint = "%d g por golpe   ·   Completa el Cheddar para mantener el clic" % t.power_g
		_stock.text = hint
	if not _info.visible:
		return
	var status := "Sin movimiento"
	if not _player.controls_active:
		status = "Cursor libre · Clic para volver"
	elif _player.last_motion_ms >= 0:
		status = "Último movimiento hace %d ms" % (Time.get_ticks_msec() - _player.last_motion_ms)
	_info.text = "%s   ·   %d FPS" % [status, Engine.get_frames_per_second()]

func bind(player: Farmer, market: Market) -> void:
	_player = player
	_bag = player.bag
	_bag.changed.connect(_inventory)
	player.wallet.changed.connect(_balance)
	player.probe.focused.connect(_focus)
	player.probe.harvested.connect(_pickup)
	market.completed.connect(_sale)
	_inventory(_bag.grams,_bag.capacity)
	_balance(player.wallet.cents)

static func mass(grams: int) -> String:
	if grams < 1000:
		return "%d g" % grams
	var tonnes := grams >= 1000000
	var digits := ("%.6f" % (grams / 1000000.0)) if tonnes else ("%.3f" % (grams / 1000.0))
	return digits.rstrip("0").trim_suffix(".").replace(".",",") + (" t" if tonnes else " kg")

func _money(cents: int) -> String:
	@warning_ignore("integer_division")
	var euros := str(cents / 100)
	for i in range(euros.length()-3,0,-3):
		euros = euros.insert(i,".")
	return "%s,%02d €" % [euros, cents % 100]

func _balance(cents: int) -> void:
	_cash.text = _money(cents)
	var width := _cash.get_theme_default_font().get_string_size(_cash.text,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	_cash.add_theme_font_size_override("font_size",mini(26,floori(26*184/maxf(1,width))))

func _inventory(amount: int, capacity: int) -> void:
	_weight.text = "%s  /  %s" % [mass(amount),mass(capacity)]
	var slots := PackedStringArray()
	var p := _player.progress
	for id in ["hands","knife","grater"]:
		if id == "hands" or p.level(id):
			var title: String = "Manos" if id == "hands" else Progression.find(id).title
			slots.append(("[%d  %s]" if p.equipped == id else "%d  %s") % [slots.size()+1,title])
	_slots.text = "      ·      ".join(slots)
	_slots.visible = slots.size() > 1
	_stock.offset_top = -101 if _slots.visible else -56
	_stock.offset_bottom = -64 if _slots.visible else -19
	_full.text = "Mochila llena   ·   Ve al puesto de venta"
	if p.level("knife"):
		_full.text = "Bruto %s    ·    Cortado %s    ·    Rallado %s" % [mass(_bag.amount(p.RAW)),mass(_bag.amount(p.find("knife").tool.output)),mass(_bag.amount(p.find("grater").tool.output))]
	_bar.max_value = capacity
	_bar.value = amount
	_update_target()

func _focus(target: InteractionTarget) -> void:
	if _target:
		_target.info_changed.disconnect(_update_target)
	_target = target
	if _target:
		_target.info_changed.connect(_update_target)
	_update_target()

func _update_target() -> void:
	_full.visible = _player.progress.level('knife') > 0 or (_bag.free_space() == 0 and not (_target is SaleStall))
	_prompt.text = ""
	_progress.text = ""
	_meter.hide()
	if not _target:
		return
	_prompt.text = _target.prompt
	if _target is CheeseBlock and _player.progress.equipped == "knife":
		_prompt.text = "Clic izq.   ·   Corte profundo"
	if _target is SaleStall and not _target.is_shop:
		if _bag.grams == 0:
			_prompt.text = "Mochila vacía"
		else:
			_prompt.text += "   ·   "+_money(_target.market.value(_bag))
	if _target.progress() >= 0.0:
		if _bag.free_space() == 0:
			_prompt.text = "Mochila llena   ·   Ve al puesto de venta" if _player.progress.level('knife') else ""
		if _target is CheeseBlock and _target.volume and _target.block_id:
			var b: Dictionary = D.BLOCKS[_target.block_id]
			if _target.locked:
				_prompt.text = get_parent().world.reason(b.requires,b.zone)
			var v: CheeseVolume = _target.volume
			_progress.text = "%s · %s    %s / %s    %.1f %%" % [b.name,D.KINDS[b.kind].name,mass(v.remaining),mass(v.total),floorf(_target.progress()*1000)/10]
			_progress.text = _progress.text.replace(".",",")
			if _target.has_meta("order"):
				_progress.text = _progress.text.replace(b.name,"Pedido")
			_meter.value = _target.progress()*100
			_meter.show()

var sale_hint := ""
var streak := 0
var last_pickup := -1.0

func _pickup(_tool: HarvestTool, _point: Vector3, amount: int) -> void:
	var now: float = get_parent().world.seconds
	streak = streak+amount if now-last_pickup < .82 else amount
	last_pickup = now
	var text := "+" + mass(amount)
	if streak > amount:
		text += "   ·   Serie de "+mass(streak)
	if _target and _target.progress() == 1.0:
		text += "   ·   ¡Bloque completado!"
	_show_notice(text, 1.0)

func _sale(sale: Market.Sale) -> void:
	if sale.origin != Market.Sale.Origin.MANUAL:
		return
	streak = 0
	sale_hint = ""
	var p := _player.progress
	var power := p.find("power")
	if power and p.available(power) and _player.wallet.cents >= p.price(power):
		sale_hint = "Mejora tu agarre en el puesto verde"
	elif p.find("bag") and p.available(p.find("bag")) and _player.wallet.cents >= p.find("bag").base_cents:
		sale_hint = "Amplía la mochila en el puesto verde"

func sale_presenting(active: bool) -> void:
	_prompt.visible = not active or not (_target is SaleStall and not _target.is_shop and not _bag.grams)
	if not active and sale_hint:
		if _target is SaleStall and not _target.is_shop and not _bag.grams:
			_show_notice(sale_hint,2.5)
		sale_hint = ""

func _show_notice(text: String, hold: float) -> void:
	if _fade:
		_fade.kill()
	_notice.text = text
	_notice.modulate.a = 1.0
	_fade = create_tween()
	_fade.tween_property(_notice,"offset_top",-96.0,.13).from(-82.0)
	_fade.tween_interval(hold)
	_fade.tween_property(_notice,"modulate:a",0.0,.32)


func guide(point: Vector3, distance: float) -> void:
	if distance == INF:
		_guide.text = ""
		return
	var local := _player.camera.to_local(point)
	var direction := "Gira a la derecha" if local.x > 0 else "Gira a la izquierda"
	if local.z < 0 and absf(local.x) < -local.z*.4:
		direction = "Abajo" if local.y < -.35 else "Arriba" if local.y > .35 else "Delante"
	var hint := "Acércate" if distance > _player.probe.tool.gather_reach else "Mantén F para recoger"
	if not _player.probe.tool.power_g:
		hint = "Equipa las manos con 1"
	elif not _bag.free_space():
		hint = "Mochila llena"
	_guide.text = "Restos   ·   %s   %.1f m   ·   %s" % [direction,distance,hint]

func banner(title: String, detail: String, icon: String) -> void:
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.add_theme_stylebox_override("panel",_style(CREAM,16))
	var row := HBoxContainer.new()
	panel.add_child(row)
	row.add_theme_constant_override("separation",16)
	var emblem := TextureRect.new()
	row.add_child(emblem)
	emblem.texture = load("res://data/icons/"+icon+".svg")
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(62,68)
	emblem.self_modulate = Geometry.P.PINE
	var text := Label.new()
	row.add_child(text)
	text.text = title+"\n"+detail
	text.add_theme_color_override("font_color",INK)
	text.add_theme_font_size_override("font_size",19)
	panel.size = panel.get_combined_minimum_size()+Vector2(32,16)
	panel.position.x = (get_viewport().get_visible_rect().size.x-panel.size.x)*.5
	var tween := panel.create_tween()
	tween.tween_property(panel,"position:y",32,.42).from(-140).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(3)
	tween.tween_property(panel,"modulate:a",0,.45)
	tween.tween_callback(panel.queue_free)
