extends Node3D

const D = preload("res://data/world.gd")
var bursts := []
var shavings := {}
var chips: Array[MeshInstance3D] = []
var cursor := 0
var recoil := 1.0
var settings := {}
var _hands: Array[Node3D] = []
var _sleeves: Array[Node3D] = []
var _fingers: Array[Node3D] = []
var _motion: Tween
@onready var foley := preload("res://systems/foley.gd").new()

@onready var _blade := Node3D.new()
@onready var _grater := Node3D.new()
func _ready() -> void:
	add_child(foley)
	for side: int in [-1, 1]:
		var hand := Node3D.new()
		hand.scale = Vector3.ONE * .79
		add_child(hand)
		_hands.append(hand)
		_sleeves.append(Geometry.box(self, Vector3.ZERO, Vector3(.12,.112,1), Geometry.P.PINE))
		var skin := Color("#eeb183")
		Geometry.box(hand, Vector3.ZERO, Vector3(.138,.09,.135), skin)
		Geometry.box(hand, Vector3(0,-.018,.16), Vector3(.155,.14,.22), Geometry.P.PINE)
		Geometry.box(hand, Vector3(0,-.009,.079), Vector3(.163,.136,.05), Color("#ffe4ac"))
		Geometry.box(hand, Vector3(-side*.076,.015,-.033), Vector3(.049,.061,.099), skin).rotation.y = side*.34
		for i in 4:
			var joint := Node3D.new()
			hand.add_child(joint)
			joint.position = Vector3((i-1.5)*.034,0,-.06)
			_fingers.append(joint)
			Geometry.box(joint, Vector3(0,0,-.036), Vector3(.031,.057,.086-absf(i-1.5)*.012), skin)
	_hands[1].add_child(_blade)
	_hands[1].add_child(_grater)
	var steel := Geometry.P.STEEL
	for item in [_blade,_grater]:
		Geometry.box(item,Vector3(0,.045,-.06),Vector3(.052,.055,.23),Color("#8b4329"))
		item.rotation.x = .55
		item.hide()
	Geometry.box(_blade,Vector3(0,.055,-.31),Vector3(.018,.105,.32),steel)
	Geometry.box(_blade,Vector3(0,.005,-.31),Vector3(.021,.016,.32),Color.WHITE)
	Geometry.box(_grater,Vector3(0,.045,-.32),Vector3(.2,.026,.32),steel)
	for i in 5:
		for j in 4:
			Geometry.box(_grater,Vector3((j-1.5)*.043,.061,-.21-i*.054),Vector3(.026,.012,.02),Color("#55717b"))
	for child in find_children("*", "MeshInstance3D", true, false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pose(0.0)
	for i in 6:
		var burst := preload("res://tools/crumbs.tscn").instantiate()
		add_child(burst)
		burst.top_level = true
		burst.global_transform = Transform3D.IDENTITY
		bursts.append(burst)
	for i in 3:
		var chip := MeshInstance3D.new()
		add_child(chip)
		chip.top_level = true
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chip.hide()
		chips.append(chip)

func _pose(weight: float) -> void:
	weight *= recoil*settings.get("motion",1.0)
	for i in 2:
		var side := i*2 - 1
		_hands[i].position = Vector3(side*(.36-.275*weight), -.276+.21*weight, -.44-.18*weight)
		_hands[i].rotation = Vector3(.28-.3*weight, side*.48, side*(.73+.38*weight))
		if i == 1 and _blade.visible:
			_hands[i].position.x -= weight*.15
			_hands[i].rotation.z -= weight*1.25
			_hands[i].position.y += .06 - weight*.09
		if i == 1 and _grater.visible:
			_hands[i].position.z += .32*weight
			_hands[i].position.y -= .09*weight
			_hands[i].rotation.z -= .45
		var wrist := _hands[i].transform * Vector3(0,-.018,.205)
		var elbow := Vector3(side*.53,-.42,-.14)
		var direction := elbow - wrist
		_sleeves[i].position = (wrist + elbow)*.5
		_sleeves[i].basis = Basis.looking_at(direction).scaled_local(Vector3(1,1,direction.length()))
	for finger in _fingers:
		finger.rotation.x = -.3 - weight*1.1

func equip(animation: StringName) -> void:
	if _motion:
		_motion.kill()
	_blade.visible = animation == &"knife"
	_grater.visible = animation == &"grater"
	_pose(0)

func _animate(duration: float, loops: int, tool: HarvestTool = null, kind := "") -> void:
	if _motion:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_SINE).set_loops(loops)
	var beat := duration/loops
	_motion.tween_method(_pose,0.0,-.09,beat*.10)
	_motion.tween_method(_pose,-.09,1.0,beat*.21)
	if tool:
		_motion.tween_callback(stroke.bind(tool,kind))
	_motion.tween_method(_pose,1.0,.76,beat*.13)
	_motion.tween_method(_pose,.76,0.0,beat*.56)

func work(tool: HarvestTool, kind: String) -> void:
	recoil = 1.0
	_animate(tool.seconds, 3 if _grater.visible else 2,tool,kind)

func stroke(tool: HarvestTool, kind: String) -> void:
	foley.cue("grate" if _grater.visible else "cut")
	if _grater.visible and settings.particles > 0 and D.KINDS.has(kind):
		var origin := _grater.to_global(Vector3(0,.04,-.3))
		if not shavings.has(kind):
			var k: Dictionary = D.KINDS[kind]
			var mat: ShaderMaterial = load("res://art/"+k.material+".tres").duplicate()
			mat.set_shader_parameter("base_color",Color(k.pulp) if k.has("pulp") else mat.get_shader_parameter("interior"))
			shavings[kind] = mat
		bursts[5].fire(origin,shavings[kind],1,ceili(3*settings.particles),tool.scatter)

func play(tool: HarvestTool, point: Vector3, amount: int) -> void:
	var intensity: float = get_parent().get_parent().impact
	recoil = clampf(.86+.022*sqrt(amount)*intensity,.86,1.08)
	_animate(tool.interval*.78,1)
	var block: CheeseBlock = get_parent().get_node("Probe").source_block
	if is_instance_valid(block) and block.kind:
		spray(tool,point,amount,block)
		foley.strike(tool,block.kind,point,amount)
	var full: bool = get_parent().get_node("Probe").bag.free_space() == 0
	get_tree().create_timer(.25).timeout.connect(foley.cue.bind("full" if full else "pickup"))

# Cosmetic only. Inventory already owns the entire accepted amount.
func spray(tool: HarvestTool, point: Vector3, amount: int, block: CheeseBlock) -> void:
	var density: float = settings.particles
	if not tool.particles or density <= 0:
		return
	var brittle: float = D.KINDS[block.kind].crunch
	var force := minf(1.6,.55+sqrt(amount)*.1)
	var start := point + point.direction_to(global_position)*.065
	var count := ceili((3+brittle*4)*force*density)
	var shape := 1 if tool.shaving else 2
	bursts[cursor*2].fire(start,block.flesh,shape,count,force*tool.scatter*recoil)
	bursts[cursor*2+1].fire(start,block.variety,0,count+1,.7+brittle)
	var chip := chips[cursor]
	chip.mesh = bursts[0].fragments[shape]
	chip.material_override = Geometry.paint(Color("#ffb411")) if block.golden else block.flesh
	chip.show()
	cursor = (cursor+1)%chips.size()
	var drift := Vector3(randf_range(-.14,.14),.2,0)
	var tween := create_tween()
	tween.tween_method(fly.bind(chip,start,drift,force),0.0,1.0,.32)
	tween.tween_callback(chip.hide)

func fly(t: float, chip: MeshInstance3D, start: Vector3, drift: Vector3, force: float) -> void:
	var arc := start+drift*t*3-Vector3.UP*t*t*.64
	var palm := global_position+global_basis.orthonormalized()*Vector3(.07,-.055,-.18)
	chip.global_position = arc.lerp(palm,t*t*t)
	chip.rotation = Vector3(t*3,drift.x*12,t*1.5)
	chip.scale = Vector3.ONE*force*1.6*(1.01-t*t)
