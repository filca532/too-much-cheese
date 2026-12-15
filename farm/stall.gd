class_name SaleStall
extends InteractionTarget

signal shopping
enum Kind { SALE, SKILLS, TOOLS, ROBOTICS }
@export var kind := Kind.SALE
var is_shop: bool:
	get: return kind != Kind.SALE

@onready var market: Market = $Market
@onready var audio: AudioStreamPlayer3D = $Audio
@onready var _sign := Label3D.new()
var _bell := Tones.note(880, 880, .28)

func _ready() -> void:
	prompt = "E   ·   Vender todo"
	if is_shop:
		prompt = ["","E   ·   Ver habilidades","E   ·   Ver herramientas",""][kind]
	var wood := Geometry.P.WOOD
	var trim := Color("#ffc881")
	var red := Color("#525297") if kind == Kind.TOOLS else Geometry.P.PINE if is_shop else Geometry.P.RED
	Geometry.box(self, Vector3(0,.52,0), Vector3(3.1,1.04,1.6), wood, true)
	Geometry.box(self, Vector3(0,1.08,0), Vector3(3.35,.14,1.82), trim, true)
	for x: float in [-1.4,1.4]:
		for z: float in [-.72,.72]:
			Geometry.box(self, Vector3(x,1.41,z), Vector3(.16,2.82,.16), wood, true)
	if kind == Kind.SKILLS:
		for side in [-1,1]:
			Geometry.box(self,Vector3(side*.96,3,0),Vector3(2.12,.2,2.4),red).rotation.z = -side*.36
			Geometry.box(self,Vector3(side*.96,3,1.21),Vector3(2.14,.12,.1),trim).rotation.z = -side*.36
	elif kind == Kind.TOOLS:
		Geometry.box(self,Vector3(0,2.87,0),Vector3(3.9,.38,2.28),red)
		for i in 5:
			Geometry.box(self,Vector3(i*.76-1.52,3.16,0),Vector3(.51,.28,2.13),red)
	else:
		for i in 11:
			var tint := red if i%2 == 0 else Geometry.P.CREAM
			var x := (i-5)*.34
			Geometry.box(self, Vector3(x,2.84,0), Vector3(.34,.14,2.35), tint).rotation.x = .18
			Geometry.box(self, Vector3(x,2.52,1.13), Vector3(.34,.28,.09), tint)
	Geometry.box(self, Vector3(0,2.08,.88), Vector3(2.6,.6,.12), wood, true)
	# Painted fascia and braced timber beneath the counter.
	Geometry.box(self,Vector3(0,.88,.813),Vector3(2.84,.12,.04),red)
	Geometry.box(self,Vector3(0,.13,.813),Vector3(2.84,.12,.04),trim)
	for side in [-1,1]:
		var brace := Geometry.box(self,Vector3(side*.74,.5,.82),Vector3(1.34,.1,.05),trim)
		brace.rotation.z = side*.43
		var peg := CylinderMesh.new()
		peg.radial_segments = 8
		peg.height = .04
		peg.top_radius = .047
		peg.bottom_radius = .047
		Geometry.piece(self,peg,Vector3(side*1.17,2.08,.95),Geometry.P.CHEESE).rotation.x = PI/2
	add_child(_sign)
	_sign.position = Vector3(0,2.08,.96)
	_sign.text = ["VENTA DE QUESO","HABILIDADES","HERRAMIENTAS","ROBÓTICA"][kind]
	_sign.font_size = 66
	_sign.outline_size = 4
	_sign.pixel_size = .0038
	_sign.modulate = Color("#ffebaa")
	for i in (0 if is_shop else 3):
		Geometry.box(self, Vector3(-.84+i*.47,1.31,.32), Vector3(.4,.32,.45), Geometry.P.CHEESE, true)
	# Include the open service window in the interaction ray.
	var window := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.8, .68, .06)
	window.shape = shape
	add_child(window)
	window.position = Vector3(0,1.47,.74)
	audio.stream = _bell

func focus(active: bool) -> void:
	_sign.modulate = Color.WHITE if active else Color("#ffebaa")

func use(_point: Vector3, _tool: HarvestTool, bag: Inventory, wallet: Wallet) -> int:
	if kind == Kind.ROBOTICS:
		return 0
	if is_shop:
		shopping.emit()
		return 0
	if bag.grams == 0:
		return 0
	var proceeds := market.sell(bag, wallet)
	audio.pitch_scale = 1.0
	audio.play()
	var tween := create_tween()
	tween.tween_property(_sign, "scale", Vector3.ONE*1.11, .11)
	tween.tween_callback(func() -> void:
		audio.pitch_scale = 1.5
		audio.play())
	tween.tween_property(_sign, "scale", Vector3.ONE, .22)
	return proceeds
