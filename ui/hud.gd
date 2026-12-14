class_name FarmHUD
extends CanvasLayer

const CREAM := Color("#fff9df")
const GOLD := Color("#ffcf46")
const DARK := Color("#19352ff2")
var _cash := Label.new()
var _weight := Label.new()
var _bar := ProgressBar.new()
var _prompt := Label.new()
var _progress := Label.new()
var _notice := Label.new()
var _full := Label.new()
var _info := Label.new()
var _player: Farmer
var _target: InteractionTarget
var _bag: Inventory
var _fade: Tween

func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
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
		label.add_theme_color_override("font_outline_color", Color("#102b29"))
		label.add_theme_constant_override("outline_size", 7)
	label.offset_left = rect.position.x
	label.offset_top = rect.position.y
	label.offset_right = rect.end.x
	label.offset_bottom = rect.end.y

func _ready() -> void:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.position = Vector2(24,24)
	panel.size = Vector2(238,116)
	panel.add_theme_stylebox_override("panel", _style(DARK,18))
	_label(panel,_cash,Rect2(18,9,205,40),27,GOLD)
	_label(panel,_weight,Rect2(18,51,210,28),16,CREAM)
	panel.add_child(_bar)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.position = Vector2(18,88)
	_bar.size = Vector2(202,10)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background",_style(Color("#48625b"),5))
	_bar.add_theme_stylebox_override("fill",_style(GOLD,5))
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
	_label(self,_progress,Rect2(-235,63,470,28),16,GOLD,true)
	_label(self,_notice,Rect2(-240,-87,480,38),24,GOLD,true)
	_label(self,_full,Rect2(-290,-137,580,36),19,CREAM,true)
	_full.text = "Mochila llena   ·   Ve al puesto de venta"
	_label(self,_info,Rect2(24,148,420,34),16,CREAM)
	_info.add_theme_stylebox_override("normal",_style(DARK,8))
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.hide()
	set_process(false)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"input_info"):
		_info.visible = not _info.visible
		set_process(_info.visible)

func _process(_delta: float) -> void:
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
	market.sold.connect(_sale)
	_inventory(_bag.grams,_bag.capacity)
	_balance(player.wallet.cents)

func _money(cents: int) -> String:
	@warning_ignore("integer_division")
	return "%d,%02d €" % [cents / 100, cents % 100]

func _balance(cents: int) -> void:
	_cash.text = _money(cents)

func _inventory(amount: int, capacity: int) -> void:
	_weight.text = ("Queso    %.3f / %s kg" % [amount*.001, str(capacity*.001)]).replace(".",",")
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
	_full.visible = _bag.free_space() == 0 and not (_target is SaleStall)
	_prompt.text = ""
	_progress.text = ""
	if not _target:
		return
	_prompt.text = _target.prompt
	if _target is SaleStall and _bag.grams == 0:
		_prompt.text = "Mochila vacía"
	if _target.progress() >= 0.0:
		if _bag.free_space() == 0:
			_prompt.text = ""
		_progress.text = ("%.1f %% extraído" % (_target.progress()*100)).replace(".",",")

func _pickup(_tool: HarvestTool, _point: Vector3, amount: int) -> void:
	var text := "+%d g" % amount
	if _target and _target.progress() == 1.0:
		text += "   ·   ¡Bloque completado!"
	_show_notice(text, 1.0)

func _sale(proceeds: int) -> void:
	_show_notice("+ " + _money(proceeds),1.5)

func _show_notice(text: String, hold: float) -> void:
	if _fade:
		_fade.kill()
	_notice.text = text
	_notice.modulate.a = 1.0
	_fade = create_tween()
	_fade.tween_interval(hold)
	_fade.tween_property(_notice,"modulate:a",0.0,.32)
