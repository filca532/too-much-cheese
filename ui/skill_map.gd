extends Control

signal selected(skill: Upgrade)
const COLORS := {"Fuerza":Color("#ff9568"),"Transporte":Color("#83dfb0"),
	"Agilidad":Color("#95cbff"),"Economía":Geometry.P.CHEESE,"Maestría":Color("#dbb8ff")}
const PAPER := Geometry.P.CREAM
const INK := Geometry.P.INK
var p: Progression
var wallet: Wallet
var skills: Array[Upgrade] = []
var bounds: Rect2
var current: Upgrade
var zoom := 1.0
var offset := Vector2.ZERO
var dragging := false
var start: Vector2
var hover: Upgrade
var pulse := 1.0
var animation: Tween
var revealed: Array[String] = []

func setup(progress: Progression, cash: Wallet) -> void:
	p = progress
	wallet = cash
	clip_contents = true
	for u in p.CATALOG:
		if u and not u.tool:
			bounds = Rect2(u.position,Vector2.ZERO) if skills.is_empty() else bounds.expand(u.position)
			skills.append(u)
	resized.connect(center)
	mouse_exited.connect(func(): hover = null; queue_redraw())

func center() -> void:
	zoom = clampf(size.x/(bounds.size.x+164),.48,1.25)
	var focus_y := bounds.position.y if not current else current.position.y
	var top := 110.0 if focus_y == bounds.position.y else size.y*.42
	offset = Vector2(size.x*.5-bounds.get_center().x*zoom,top-focus_y*zoom)
	queue_redraw()

func constrain() -> void:
	offset = offset.clamp(size*.5-bounds.end*zoom,size*.5-bounds.position*zoom)
	queue_redraw()

func hit(point: Vector2) -> Upgrade:
	for u in skills:
		if p.shown(u) and (u.position*zoom+offset).distance_to(point) <= 43*zoom:
			return u
	return null

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				start = event.position
				dragging = true
			elif dragging:
				dragging = false
				var target := hit(event.position)
				if target and event.position.distance_to(start) < 6:
					selected.emit(target)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var old := zoom
			zoom = clampf(zoom*(1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1/1.15),.42,1.85)
			offset = event.position-(event.position-offset)*zoom/old
			constrain()
	elif event is InputEventMouseMotion:
		if dragging:
			offset += event.relative
			constrain()
		hover = hit(event.position)
		mouse_default_cursor_shape = CURSOR_DRAG if dragging else CURSOR_POINTING_HAND if hover else CURSOR_MOVE
		queue_redraw()

func celebrate(new_ids: Array[String]) -> void:
	revealed = new_ids
	if animation:
		animation.kill()
	animation = create_tween()
	animation.tween_method(func(t: float): pulse = t; queue_redraw(),0.0,1.0,.62)

func tint(u: Upgrade) -> Color:
	return COLORS.get(u.category,PAPER)

func caption(at: Vector2, value: String, color: Color, pixels := 15) -> void:
	draw_string(get_theme_default_font(),at-Vector2(105,0),value,HORIZONTAL_ALIGNMENT_CENTER,210,pixels,color)

func ring(at: Vector2, radius: float, color: Color, width: float) -> void:
	draw_arc(at,radius,0,TAU,72,color,width,true)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#192b2b"))
	for x in range(int(fmod(offset.x,32)),int(size.x),32):
		for y in range(int(fmod(offset.y,32)),int(size.y),32):
			draw_circle(Vector2(x,y),1.25,Color("#30413b"))
	draw_set_transform(offset,0,Vector2.ONE*zoom)
	for u in skills:
		for id in u.dependencies:
			var parent := p.find(id)
			if not parent:
				continue
			var a := parent.position
			var b := u.position
			if minf(a.y,b.y)*zoom+offset.y > size.y or maxf(a.y,b.y)*zoom+offset.y < 0:
				continue
			var lit := p.level(id) > 0
			var color := tint(parent) if lit else Color("#40524d")
			draw_line(a,b,INK,9,true)
			draw_line(a,b,color,4 if lit else 2,true)
			draw_circle(a.lerp(b,.5),4,color,true,-1,true)
	for u in skills:
		var y := u.position.y*zoom + offset.y
		if y > -90*zoom and y < size.y+90*zoom:
			draw_skill(u)

func draw_skill(u: Upgrade) -> void:
	var pos := u.position
	var color := tint(u)
	if u.dependencies.is_empty():
		caption(pos-Vector2(0,59),u.category.to_upper(),color,18)
	if not p.shown(u):
		draw_circle(pos,22,Color("#233636"),true,-1,true)
		ring(pos,22,Color("#425550"),2)
		caption(pos+Vector2(0,6),"?",Color("#819089"),18)
		return
	var owned := p.level(u.id) > 0
	var locked := not owned and not p.available(u)
	var affordable := wallet.cents >= p.price(u)
	var edge := color if owned or (affordable and not locked) else Color("#83938a")
	if revealed.has(u.id) and pulse < 1:
		ring(pos,35+18*pulse,Color(color,1-pulse),6)
	var fill := color if owned else INK.lerp(color,.24 if not locked else .04)
	draw_circle(pos+Vector2(0,5),37,Color("#111d1d"),true,-1,true)
	if u == current or u == hover or u.special:
		ring(pos,42,PAPER if u == current else color,3 if u == current else 1.5)
	draw_circle(pos,35,fill,true,-1,true)
	ring(pos,35,edge,4 if owned or affordable and not locked else 2)
	if u.icon:
		draw_texture_rect(u.icon,Rect2(pos-Vector2.ONE*23,Vector2.ONE*46),false,INK if owned else Color.WHITE if not locked else edge)
	if owned:
		var badge := pos+Vector2(26,-24)
		draw_circle(badge,12,PAPER,true,-1,true)
		draw_polyline(PackedVector2Array([badge+Vector2(-6,0),badge+Vector2(-2,4),badge+Vector2(6,-5)]),INK,3,true)
	else:
		var price := ("%.2f €" % (p.price(u)*.01)).replace(".",",")
		draw_rect(Rect2(pos+Vector2(-45,44),Vector2(90,19)),Color("#192b2b"))
		caption(pos+Vector2(0,58),"Requisitos" if locked else price,edge if locked else color if affordable else PAPER,15)
	if u == current and pulse < 1:
		ring(pos,42+pulse*36,Color(color,1-pulse),5)
		for i in 12:
			draw_circle(pos+Vector2.RIGHT.rotated(i*TAU/12)*(42+55*pulse),4*(1-pulse),PAPER)
