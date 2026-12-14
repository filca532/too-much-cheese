class_name SaleStall
extends InteractionTarget

@onready var market: Market = $Market
@onready var audio: AudioStreamPlayer3D = $Audio
var _sign := Label3D.new()
var _bell := Tones.note(880, 880, .28)

func _ready() -> void:
	prompt = "E   ·   Vender todo"
	var wood := Color("#995336")
	var trim := Color("#ffc881")
	var red := Color("#d94639")
	Geometry.box(self, Vector3(0,.52,0), Vector3(3.1,1.04,1.6), wood, true)
	Geometry.box(self, Vector3(0,1.08,0), Vector3(3.35,.14,1.82), trim, true)
	for x: float in [-1.4,1.4]:
		for z: float in [-.72,.72]:
			Geometry.box(self, Vector3(x,1.41,z), Vector3(.16,2.82,.16), wood, true)
	for i in 11:
		var tint := red if i%2 == 0 else Color("#fff1c8")
		var x := (i-5)*.34
		Geometry.box(self, Vector3(x,2.84,0), Vector3(.34,.14,2.35), tint).rotation.x = .18
		Geometry.box(self, Vector3(x,2.52,1.13), Vector3(.34,.28,.09), tint)
	Geometry.box(self, Vector3(0,2.08,.88), Vector3(2.6,.6,.12), wood, true)
	add_child(_sign)
	_sign.position = Vector3(0,2.08,.96)
	_sign.text = "VENTA DE QUESO"
	_sign.font_size = 66
	_sign.outline_size = 4
	_sign.pixel_size = .0038
	_sign.modulate = Color("#ffebaa")
	for i in 3:
		Geometry.box(self, Vector3(-.84+i*.47,1.31,.32), Vector3(.4,.32,.45), Color("#ffb916"), true)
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
