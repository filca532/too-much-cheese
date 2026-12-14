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
var _phase := 0.0
var controls_active := true
var last_motion_ms: int = -1

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	probe.add_exception(self)
	probe.bag = bag
	probe.wallet = wallet
	probe.harvested.connect($Camera/Hands.play)

func _input(event: InputEvent) -> void:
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
		rotate_y(-movement.x * sensitivity)
		camera.rotation.x = clampf(camera.rotation.x - movement.y * sensitivity, -1.53, 1.53)

func _physics_process(delta: float) -> void:
	var active := controls_active
	var input := Input.get_vector(&"left", &"right", &"forward", &"back") if active else Vector2.ZERO
	var pace := sprint_speed if Input.is_action_pressed(&"sprint") else speed
	var target := basis * Vector3(input.x, 0, input.y) * pace
	var rate := braking if input.is_zero_approx() else acceleration
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(target, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif active and Input.is_action_just_pressed(&"jump"):
		velocity.y = jump_speed
	move_and_slide()
	var offset := 0.0
	if bob_enabled and is_on_floor():
		var travel := get_real_velocity().length()
		_phase += travel * delta * bob_frequency
		offset = sin(_phase) * bob_amplitude * minf(travel / speed, 1.0)
	camera.position.y = lerpf(camera.position.y, eye_height + offset, 1.0 - exp(-18.0 * delta))
