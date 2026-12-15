extends Node3D

var _hands: Array[Node3D] = []
var _sleeves: Array[Node3D] = []
var _fingers: Array[Node3D] = []
var _motion: Tween
var _pluck := Tones.note(395, 96, .13)

@onready var _blade := Node3D.new()
@onready var _grater := Node3D.new()
var _slice := Tones.note(1300,290,.19)
var _scrape := Tones.note(230,85,.34)

func _ready() -> void:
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

func _pose(weight: float) -> void:
	for i in 2:
		var side := i*2 - 1
		_hands[i].position = Vector3(side*(.36-.275*weight), -.276+.21*weight, -.44-.18*weight)
		_hands[i].rotation = Vector3(.28-.3*weight, side*.48, side*(.73+.38*weight))
		if i == 1 and _blade.visible:
			_hands[i].rotation.z -= weight*1.25
			_hands[i].position.y += .06 - weight*.09
		if i == 1 and _grater.visible:
			_hands[i].position.z += .14*weight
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

func _animate(duration: float, loops: int) -> void:
	if _motion:
		_motion.kill()
	_motion = create_tween().set_trans(Tween.TRANS_SINE).set_loops(loops)
	_motion.tween_method(_pose, 0.0, 1.0, duration*.36/loops)
	_motion.tween_method(_pose, 1.0, 0.0, duration*.64/loops)

func work(tool: HarvestTool) -> void:
	_animate(tool.seconds, 3 if _grater.visible else 2)
	$Audio.stream = _scrape if _grater.visible else _slice
	$Audio.play()

func play(tool: HarvestTool, point: Vector3, _amount: int) -> void:
	_animate(tool.interval*.9,1)
	if tool.particles:
		var burst := tool.particles.instantiate() as CPUParticles3D
		get_tree().current_scene.add_child(burst)
		burst.global_position = point + point.direction_to(global_position)*.09
		burst.look_at(global_position,global_basis.y)
		burst.finished.connect(burst.queue_free)
		burst.emitting = true
	$Audio.stream = tool.sound if tool.sound else (_slice if _blade.visible else _pluck)
	var target = get_parent().get_node("Probe").target
	var pitch: float = preload("res://data/world.gd").KINDS[target.kind].pitch if target is CheeseBlock and target.kind else 1.0
	$Audio.pitch_scale = randf_range(.93,1.08)*pitch
	$Audio.play()
