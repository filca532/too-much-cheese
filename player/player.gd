class_name Farmer
extends CharacterBody3D

@export var speed: float = 4.8
@export var sprint_speed: float = 7.8
@export var acceleration: float = 26.0
@export var braking: float = 32.0
@export var jump_speed: float = 5.2
@export_range(0.0001, 0.01, 0.0001) var sensitivity: float = 0.0022
@export var bob_enabled: bool = true
@export var bob_amplitude: float = 0.025
@export var bob_frequency: float = 2.2
@onready var camera: Camera3D = $Camera
@onready var eye_height: float = camera.position.y
@onready var bag: Inventory = $Inventory
@onready var wallet: Wallet = $Wallet
@onready var probe: InteractionProbe = $Camera/Probe
var progress: Progression
var modal := false
var processing := 0.0
var work_move := 0.0
var hold_unlocked := false
var settings := {"bob":1.0,"shake":.55,"motion":1.0,"particles":1.0,"effects":.75,"ambient":.45,"mouse":1.0,"hold":true}
var kick := 0.0
var impact := 1.0
var _phase := 0.0
var controls_active := true
var last_motion_ms: int = -1

func _ready() -> void:
	var config := ConfigFile.new()
	if not get_tree().get_script() and config.load("user://sensaciones.cfg") == OK:
		for key in settings:
			var value = config.get_value("feel",key,settings[key])
			if typeof(value) == typeof(settings[key]):
				settings[key] = value if key == "hold" else clampf(value,.1 if key == "mouse" else 0,2 if key == "mouse" else 1)
	apply_settings()
	probe.harvested.connect(func(_t, _pos, n): kick = minf(1.0,sqrt(n/50.0))*impact)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	probe.add_exception(self)
	probe.bag = bag
	probe.wallet = wallet
	progress = Progression.new(bag.capacity, speed, sprint_speed)
	probe.harvested.connect($Camera/Hands.play)
	progress.updated.connect(refresh)
	refresh()

func apply_settings(save := false) -> void:
	probe.continuous_enabled = hold_unlocked and settings.hold
	$Camera/Hands.settings = settings
	$Camera/Hands.foley.effects = settings.effects
	$Camera/Hands.foley.air.volume_db = linear_to_db(maxf(.00001,settings.ambient)) - 14
	if save:
		var config := ConfigFile.new()
		for key in settings:
			config.set_value("feel",key,settings[key])
		config.save("user://sensaciones.cfg")

func refresh() -> void:
	var s := progress.stats()
	speed = s.speed
	sprint_speed = s.sprint
	bag.capacity = s.capacity
	probe.tool = s.tool
	probe.counter_bonus = s.counter
	work_move = s.work_move
	processing = 0.0
	$Camera/Hands.equip(probe.tool.animation)
	bag.changed.emit(bag.grams, bag.capacity)

func menu(open: bool) -> void:
	modal = open
	controls_active = not open
	probe.input_enabled = not open
	probe.wait_release = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED

func _input(event: InputEvent) -> void:
	if modal:
		return
	if controls_active:
		for id in ["hands","knife","grater"]:
			if event.is_action_pressed("slot_"+id):
				progress.equip(id)
	if event.is_action_pressed(&"release_mouse"):
		controls_active = false
		probe.input_enabled = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not controls_active:
		if event.is_action_pressed(&"extract"):
			controls_active = true
			probe.input_enabled = true
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			probe.wait_release = true
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var movement := motion.screen_relative
		if movement == Vector2.ZERO:
			movement = motion.relative
		if movement == Vector2.ZERO:
			return
		last_motion_ms = Time.get_ticks_msec()
		rotate_y(-movement.x * sensitivity * settings.mouse)
		camera.rotation.x = clampf(camera.rotation.x - movement.y * sensitivity * settings.mouse, -1.53, 1.53)

func _physics_process(delta: float) -> void:
	var t := probe.tool
	var working := controls_active and Input.is_action_pressed("process_cheese") and t.batch_g > 0 and bag.amount(t.source) > 0
	probe.input_enabled = controls_active and not working
	if working:
		if processing == 0:
			for item in bag.contents():
				if item.processing == t.source.processing:
					$Camera/Hands.work(t,str(item.variety))
					break
		processing += delta
		if processing + .00001 >= t.seconds:
			bag.process_batch(t)
			processing = 0.0
	elif processing > 0:
		$Camera/Hands.equip(t.animation)
		processing = 0
	var active := controls_active and (not working or work_move > 0)
	var input := Input.get_vector(&"left", &"right", &"forward", &"back") if active else Vector2.ZERO
	var pace := sprint_speed if Input.is_action_pressed(&"sprint") else speed
	if working:
		pace = speed * work_move
	var target := basis * Vector3(input.x, 0, input.y) * pace
	var rate := braking if input.is_zero_approx() else acceleration
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(target, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif active and not working and Input.is_action_just_pressed(&"jump"):
		velocity.y = jump_speed
	move_and_slide()
	var offset := 0.0
	if bob_enabled and is_on_floor():
		var travel := get_real_velocity().length()
		_phase += travel * delta * bob_frequency
		offset = sin(_phase) * bob_amplitude * minf(travel / speed, 1.0)
	camera.position.y = lerpf(camera.position.y, eye_height + offset * settings.bob, 1.0 - exp(-18.0 * delta))
	kick = move_toward(kick,0,delta*6)
	camera.v_offset = .009*kick*sin(kick*5.0)*settings.shake
