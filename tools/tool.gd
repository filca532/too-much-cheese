class_name HarvestTool
extends Resource

enum Pattern { SPHERE, BOX, SLICE }
@export_range(1, 100000) var power_g: int = 250
# Grams added at +100% strength. Zero uses the tool's base power.
@export_range(0, 100000) var strength_scale_g := 0
@export_range(0.01, 3.0) var radius: float = 0.42
@export_range(0.1, 10.0) var reach: float = 3.2
@export_range(0.05, 5.0) var interval: float = 0.4
@export var pattern: Pattern = Pattern.SPHERE
@export var animation: StringName = &"grab"
@export var shaving := false
@export_range(.1,2.0) var scatter := 1.0
@export_range(0,1) var resistance_factor := 1.0
@export var particles: PackedScene
@export var sound: AudioStream
@export var batch_g := 0
@export var seconds := 0.0
@export var source: CheeseProduct
@export var output: CheeseProduct
var gather_reach := 2.8
var width := 1.0
var depth := 1.0
var orientation := Basis.IDENTITY

func batches(grams: int) -> int:
	return ceili(float(grams) / batch_g) if batch_g > 0 else 0
