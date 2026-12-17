extends Control

signal selected(skill: Upgrade)
signal entered(star: Resource)

const SKY := Color("#202335")
const PAPER := Color("#fff1cc")
const FAINT := Color("#aba8b5")
const GOLD := Color("#ffce69")
const CELL := Vector2(370,278)
const MINI := .32
var p: Progression
var wallet: Wallet
var skills: Array[Upgrade] = []
var atlas: Array[Resource] = []
var star: Resource
var focus_star: Resource
var current: Upgrade
var zoom := 1.0
var offset := Vector2.ZERO
var dragging := false
var start: Vector2
var hover: Resource
var animation: Tween
var flash: Tween
var pulse := 1.0
var bought: Upgrade
var revealed: Array[String] = []

func setup(progress: Progression, cash: Wallet) -> void:
	p = progress
	wallet = cash
	clip_contents = true
	for u in p.CATALOG:
		if u and not u.tool:
			skills.append(u)
	resized.connect(center)
	mouse_exited.connect(func(): hover = null; queue_redraw())

func roots(s: Resource) -> Array[Upgrade]:
	var result: Array[Upgrade] = []
	for id in s.nodes:
		var u := p.find(id)
		if u.track == id:
			result.append(u)
	return result

func active(u: Upgrade) -> Upgrade:
	var ranks: Array = p.tracks[u.track]
	for rank: Upgrade in ranks:
		if not p.level(rank.id):
			return rank
	return ranks.back()

func owned(s: Resource) -> int:
	var n := 0
	for id in s.nodes:
		n += p.level(id)
	return n

func ready_count(s: Resource) -> int:
	var n := 0
	for id in s.nodes:
		var u := p.find(id)
		if p.available(u) and p.price(u) <= wallet.cents:
			n += 1
	return n

func view(s: Resource) -> void:
	dragging = false
	hover = null
	current = null
	var origin := size*.5
	if s and not star:
		origin = offset+s.atlas_position*zoom
	star = s
	if s:
		focus_star = s
	# Wait for the detail panel to take its share of the row.
	transition.call_deferred(origin)

func transition(origin: Vector2) -> void:
	center()
	var target := offset
	var scale_to := zoom
	animation = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	animation.tween_method(func(t: float):
		offset = origin.lerp(target,t)
		zoom = scale_to*lerpf(.36 if star else 1.18,1,t)
		queue_redraw(),0.0,1.0,.21)

func center() -> void:
	if animation:
		animation.kill()
	var bounds := Rect2()
	if star:
		for u in roots(star):
			bounds = bounds.expand(u.position)
		bounds = bounds.grow_individual(68,49,68,76)
	elif atlas:
		bounds = Rect2(atlas[0].atlas_position,Vector2.ZERO)
		for s in atlas:
			bounds = bounds.expand(s.atlas_position)
		bounds = bounds.grow_individual(185,139,185,139)
	else:
		return
	zoom = minf(size.x/bounds.size.x,size.y/bounds.size.y)
	offset = size*.5-bounds.get_center()*zoom
	queue_redraw()

func hit(point: Vector2) -> Resource:
	var local := (point-offset)/zoom
	if not star:
		for s in atlas:
			if Rect2(s.atlas_position-CELL*.5,CELL).has_point(local):
				return s
	else:
		for u in roots(star):
			if (local-u.position).length() <= 46:
				return active(u)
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
					if star:
						selected.emit(target)
					else:
						entered.emit(target)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if animation:
				animation.kill()
			var old := zoom
			zoom = clampf(zoom*(1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1/1.15),.42,2.4)
			offset = event.position-(event.position-offset)*zoom/old
			queue_redraw()
	elif event is InputEventMouseMotion:
		if dragging:
			if animation:
				animation.kill()
			offset += event.relative
		hover = hit(event.position)
		mouse_default_cursor_shape = CURSOR_DRAG if dragging else CURSOR_POINTING_HAND if hover else CURSOR_ARROW
		queue_redraw()

func navigate(direction: Vector2) -> void:
	var options: Array = roots(star) if star else atlas
	var origin: Vector2 = focus_star.atlas_position if not star else p.find(current.track).position if current else Vector2.ZERO
	var best: Resource
	var score := INF
	for item in options:
		var delta: Vector2 = (item.position if star else item.atlas_position)-origin
		var forward := direction.dot(delta)
		if forward <= 0:
			continue
		var cost := delta.length_squared()/forward
		if cost < score:
			score = cost
			best = item
	if best:
		if star:
			selected.emit(active(best))
		else:
			focus_star = best
		center()

func celebrate(ids: Array[String]) -> void:
	bought = current
	revealed = ids
	if flash:
		flash.kill()
	flash = create_tween()
	flash.tween_method(func(t: float): pulse = t; queue_redraw(),0.0,1.0,.55)

func caption(pos: Vector2, value: String, height: int, color: Color) -> void:
	var font := get_theme_default_font()
	var w := font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,height).x
	draw_string(font,pos-Vector2(w*.5,0),value,HORIZONTAL_ALIGNMENT_LEFT,-1,height,color)

func ring(pos: Vector2, radius: float, color: Color, width := 1.5) -> void:
	draw_arc(pos,radius,0,TAU,64,color,width,true)

func spark(pos: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(pos+Vector2.UP.rotated(i*PI/4)*radius*(.29 if i%2 else 1.0))
	draw_colored_polygon(points,color)

func emblem(pos: Vector2, tex: Texture2D, radius: float, tint: Color) -> void:
	draw_texture_rect(tex,Rect2(pos-Vector2.ONE*radius,Vector2.ONE*radius*2),false,tint)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),SKY)
	var rng := RandomNumberGenerator.new()
	rng.seed = 162
	for i in 310:
		var pos := Vector2(rng.randf(),rng.randf())*size
		if i%13 == 0:
			spark(pos,3.8,Color(PAPER,.35))
		else:
			draw_circle(pos,rng.randf_range(.45,1.4),Color(PAPER,rng.randf_range(.1,.36)),true,-1,true)
	draw_rect(Rect2(Vector2.ONE*6,size-Vector2.ONE*12),Color(GOLD,.3),false,1)
	if star:
		draw_set_transform(offset,0,Vector2.ONE*zoom)
		draw_star(star,false)
	else:
		for s in atlas:
			draw_set_transform(offset+s.atlas_position*zoom,0,Vector2.ONE*zoom)
			var tint: Color = s.tint
			var open := p.unlocked(s)
			var marked := hover == s or (not hover and focus_star == s)
			var pos := Vector2(0,-29)
			if marked:
				for side in [-1,1]:
					spark(Vector2(side*155,85),8,tint)
			draw_set_transform(offset+(s.atlas_position+pos)*zoom,0,Vector2.ONE*zoom*MINI)
			draw_star(s,true)
			draw_set_transform(offset+s.atlas_position*zoom,0,Vector2.ONE*zoom)
			caption(Vector2(0,92),s.title,22,tint if open else FAINT)
			var line := "%d / %d" % [owned(s),s.nodes.size()]
			var n := ready_count(s)
			if not open:
				line = "Requiere "+p.find(s.tool_id).title.to_lower() if s.tool_id and not p.level(s.tool_id) else "Ventas · %.2f €" % (s.required_cents*.01)
			elif n:
				line += "     •     %d disponible%s" % [n,"s" if n != 1 else ""]
			caption(Vector2(0,118),line,16,GOLD if n else PAPER)

func draw_star(s: Resource, mini: bool) -> void:
	var open := p.unlocked(s)
	var c: Color = s.tint if open else Color("#858394")
	var points := roots(s)
	var r := 73.0 if mini else 49.0
	for i in 8:
		draw_circle(Vector2.ZERO,r*(2.5-i*.17),Color(c,.018))
	ring(Vector2.ZERO,148,Color(c,.13),2 if mini else 1)
	ring(Vector2.ZERO,270,Color(c,.085),2 if mini else 1)
	for u in points:
		var parents := u.dependencies.duplicate()
		if not parents:
			parents.append("")
		for dep in parents:
			var start_pos := p.find(p.find(dep).track).position if dep else Vector2.ZERO
			var lit: bool = open and (not dep or p.level(dep))
			var width := 5.0 if mini else 2.0
			if lit:
				draw_line(start_pos,u.position,Color(c,1 if p.level(u.id) else .58),width,true)
			else:
				draw_dashed_line(start_pos,u.position,Color(c,.43),width,14 if mini else 7)
			if not mini and bought and bought.track == u.id and pulse < 1:
				var tip := start_pos.lerp(u.position,pulse)
				draw_line(start_pos,tip,PAPER,4,true)
				spark(tip,11,PAPER)
	for u in points:
		if mini:
			draw_circle(u.position,16,c,true,-1,true)
			if not p.level(u.id):
				draw_circle(u.position,11,SKY,true,-1,true)
			if u.special:
				spark(u.position,24,c)
		else:
			draw_node(u,c)
	draw_circle(Vector2.ZERO,r,SKY,true,-1,true)
	ring(Vector2.ZERO,r+7,c,2.5)
	draw_circle(Vector2.ZERO,r-3,c,true,-1,true)
	emblem(Vector2.ZERO,s.icon,r*.79,SKY)
	for i in 4:
		spark(Vector2.UP.rotated(i*PI/2)*(r+7),11,c)
	if not open:
		var pin := Vector2(r*.74,r*.67)
		draw_circle(pin,34,SKY)
		ring(pin-Vector2(0,6),12,PAPER,5)
		draw_rect(Rect2(pin-Vector2(18,3),Vector2(36,24)),PAPER)

func draw_node(base: Upgrade, c: Color) -> void:
	var u := active(base)
	var pos := base.position
	var done := p.level(u.id) > 0
	var seen := p.shown(u)
	var available := p.available(u)
	var afford := available and wallet.cents >= p.price(u)
	var chosen := current and current.track == base.id
	var radius := 31.0
	if pulse < 1 and (u.id in revealed or (bought and bought.track == base.id)):
		radius += 6*sin(PI*pulse)
		ring(pos,36+pulse*24,Color(PAPER,1-pulse),3)
	if chosen or hover == u:
		ring(pos,radius+8,PAPER if chosen else c,2)
	if afford:
		draw_circle(pos,radius+5,Color(GOLD,.19))
	draw_circle(pos,radius, c if done else SKY,true,-1,true)
	ring(pos,radius,GOLD if afford else c if available or done else Color(c,.4),4 if afford else 2)
	if seen:
		emblem(pos,u.icon,22,SKY if done else PAPER if available else FAINT)
	else:
		caption(pos+Vector2(0,8),"?",23,FAINT)
	if base.special:
		spark(pos-Vector2(23,23),11,c)
	if p.level(base.id) and not done:
		ring(pos,radius-5,c,2)
	if done or afford or not available:
		var badge := pos+Vector2(24,-23)
		draw_circle(badge,13,GOLD if afford else PAPER if done else FAINT,true,-1,true)
		if done:
			draw_polyline(PackedVector2Array([badge+Vector2(-7,0),badge+Vector2(-2,5),badge+Vector2(7,-5)]),SKY,3,true)
		elif afford:
			caption(badge+Vector2(0,6),"+",21,SKY)
		else:
			ring(badge-Vector2(0,3),4,SKY,2)
			draw_rect(Rect2(badge-Vector2(6,1),Vector2(12,8)),SKY)
	var tag := "Adquirida" if done else "%.2f €" % (p.price(u)*.01) if seen else "···"
	tag = tag.replace(".",",")
	var label_width := get_theme_default_font().get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+8
	draw_rect(Rect2(pos+Vector2(-label_width*.5,42),Vector2(label_width,21)),SKY)
	caption(pos+Vector2(0,59),tag,17,GOLD if afford else PAPER if seen else FAINT)
	var ranks: Array = p.tracks[base.id]
	if ranks.size() > 1:
		for i in ranks.size():
			draw_circle(pos+Vector2((i-(ranks.size()-1)*.5)*8,36),3.1,c if p.level(ranks[i].id) else Color("#686779"),true,-1,true)
