extends Node2D

const P = Geometry.P
const Profile = preload("res://data/sale_profile.gd")
var hud: FarmHUD
var profile: Profile
var reward := Label.new()
var badge := Label.new()
var automatic := Label.new()
var auto_left := 0.0
var hold := 0.0
var shown := 0
var count := 0
var start := Vector2.ZERO
var target := Vector2.ZERO
var phase := 1.0
var power := 0.0

func setup(overlay: FarmHUD, config: Profile) -> void:
	hud = overlay
	profile = config
	for label in [reward,badge,automatic]:
		add_child(label)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color",P.CREAM)
		label.add_theme_color_override("font_outline_color",P.INK)
		label.add_theme_constant_override("outline_size",6)
		label.hide()
	badge.text = "¡Nuevo récord de venta!"
	badge.position = Vector2(32,191)
	badge.add_theme_color_override("font_color",P.CHEESE)
	badge.add_theme_font_size_override("font_size",19)
	automatic.position = Vector2(304,37)
	automatic.add_theme_font_size_override("font_size",17)
	hud._cash.pivot_offset = Vector2(0,20)

func show_auto(cents: int) -> void:
	automatic.text = "Poblado   +"+hud._money(cents)
	automatic.show()
	auto_left = minf(1.3,profile.auto_interval)

func _process(delta: float) -> void:
	if hold > 0:
		hold = maxf(0,hold-delta)
		reward.modulate.a = minf(1,hold*6)
		badge.modulate.a = reward.modulate.a
		if hold <= 0:
			reward.hide()
			badge.hide()
	if auto_left > 0:
		auto_left = maxf(0,auto_left-delta)
		automatic.modulate.a = minf(1,auto_left*4)
		automatic.visible = auto_left > 0

func begin(level: int, record: bool, camera: Camera3D, point: Vector3) -> void:
	hold = 0
	power = (.16*level+(.36 if record else .08))*profile.celebration
	target = hud._cash.global_position+Vector2(-26,22)
	var bounds := get_viewport_rect().size
	start = bounds*.5 if camera.is_position_behind(point) else camera.unproject_position(point)
	start = start.clamp(bounds*.12,bounds*.88)
	count = mini(profile.coins,[1,3,5,7,10][level])
	badge.visible = record
	reward.show()
	reward.add_theme_font_size_override("font_size",23+level*3)
	reward.add_theme_color_override("font_color",P.CHEESE if level >= 2 else P.CREAM)
	reward.pivot_offset = Vector2(0,20)

func advance(t: float, cents: int) -> void:
	phase = t
	hud.sale_presenting(t < 1)
	shown = cents if t >= .81 else floori(cents*(1-pow(1-t/.81,profile.count_ease)))
	reward.text = "+"+hud._money(shown)
	var pop := sin(PI*smoothstep(.64,.99,t))
	reward.position = Vector2(32,158-14*smoothstep(0,.8,t))
	reward.scale = Vector2.ONE*(.78+.22*smoothstep(0,.12,t)+(.05+.12*power)*pop)
	reward.modulate.a = 1
	badge.modulate.a = smoothstep(.3,.55,t)
	hud._cash.scale = Vector2.ONE*(1+.09*power*pop)
	if t >= 1:
		hold = profile.hold_seconds
		hud._cash.scale = Vector2.ONE
	queue_redraw()

func _draw() -> void:
	if phase >= 1:
		return
	for i in count:
		var u := (phase-.25-.36*i/maxi(1,count-1))/.29
		if u < 0 or u >= 1:
			continue
		var pos := start.lerp(target,u*u)+Vector2(45*sin(i*4.2),-75-16*(i%3))*sin(PI*u)
		var r := 10*minf(1,minf(u,1-u)*9)
		draw_set_transform(pos,.35*sin(u*TAU),Vector2(.23+.77*absf(cos(7*u+i)),1))
		draw_circle(Vector2.ZERO,r+1.6,P.INK)
		draw_circle(Vector2.ZERO,r,P.CHEESE)
		draw_arc(Vector2.ZERO,r*.68,0,TAU,16,P.OCHRE,1.5,true)
		draw_arc(Vector2.ZERO,r*.79,3.4,4.7,8,P.CREAM,2,true)
	draw_set_transform(Vector2.ZERO)
	var flash := sin(PI*smoothstep(.54,1,phase))*power
	if flash > .01:
		for i in 8:
			var dir := Vector2.RIGHT.rotated(TAU*i/8)
			draw_line(target+dir*19,target+dir*(19+9*flash),P.CHEESE,2*flash,true)
