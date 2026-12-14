extends Node3D

var _hands: Array[Node3D] = []
var _sleeves: Array[Node3D] = []
var _fingers: Array[Node3D] = []
var _motion: Tween
var _pluck := Tones.note(395, 96, .13)

func _ready() -> void:
	for side: int in [-1, 1]:
		var hand := Node3D.new()
		hand.scale = Vector3.ONE * .79
		add_child(hand)
		_hands.append(hand)
		_sleeves.append(Geometry.box(self, Vector3.ZERO, Vector3(.12,.112,1), Color("#247673")))
		var skin := Color("#f8ae79")
		Geometry.box(hand, Vector3.ZERO, Vector3(.138,.09,.135), skin)
		Geometry.box(hand, Vector3(0,-.018,.16), Vector3(.155,.14,.22), Color("#247673"))
		Geometry.box(hand, Vector3(0,-.009,.079), Vector3(.163,.136,.05), Color("#ffe4ac"))
		Geometry.box(hand, Vector3(-side*.076,.015,-.033), Vector3(.049,.061,.099), skin).rotation.y = side*.34
		for i in 4:
			var joint := Node3D.new()
			hand.add_child(joint)
			joint.position = Vector3((i-1.5)*.034,0,-.06)
			_fingers.append(joint)
			Geometry.box(joint, Vector3(0,0,-.036), Vector3(.031,.057,.086-absf(i-1.5)*.012), skin)
	for child in find_children("*", "MeshInstance3D", true, false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pose(0.0)

func _pose(weight: float) -> void:
	for i in 2:
		var side := i*2 - 1
		_hands[i].position = Vector3(side*(.36-.275*weight), -.276+.21*weight, -.44-.18*weight)
		_hands[i].rotation = Vector3(.28-.3*weight, side*.48, side*(.73+.38*weight))
		var wrist := _hands[i].transform * Vector3(0,-.018,.205)
		var elbow := Vector3(side*.53,-.42,-.14)
		var direction := elbow - wrist
		_sleeves[i].position = (wrist + elbow)*.5
		_sleeves[i].basis = Basis.looking_at(direction).scaled_local(Vector3(1,1,direction.length()))
	for finger in _fingers:
		finger.rotation.x = -.3 - weight*1.1

func play(tool: HarvestTool, point: Vector3, _amount: int) -> void:
	if tool.animation == &"grab":
		if _motion:
			_motion.kill()
		_motion = create_tween().set_trans(Tween.TRANS_SINE)
		_motion.tween_method(_pose, 0.0, 1.0, tool.interval*.33)
		_motion.tween_method(_pose, 1.0, 0.0, tool.interval*.57)
	if tool.particles:
		var burst := tool.particles.instantiate() as CPUParticles3D
		get_tree().current_scene.add_child(burst)
		burst.global_position = point + point.direction_to(global_position)*.09
		burst.finished.connect(burst.queue_free)
		burst.emitting = true
	$Audio.stream = tool.sound if tool.sound else _pluck
	$Audio.pitch_scale = randf_range(.93,1.08)
	$Audio.play()
