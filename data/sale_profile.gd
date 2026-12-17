extends Resource

@export_group("Escala")
@export var thresholds := Vector4(1.35, 2.25, 2.95, 3.4)
@export_range(0, 2) var progression := .56
@export var reference_cents_per_kg := 1000.0
@export_range(0, 1) var record_gain := .15
@export var record_min_cents := 50
@export_group("Ritmo")
@export var seconds := PackedFloat32Array([.38,.58,.86,1.18,1.62])
@export_range(.18, 2) var hold_seconds := .55
@export_range(.4, 3) var speed := 1.0
@export_range(1, 5) var count_ease := 2.5
@export_range(.5, 2) var flight_ease := 1.15
@export_group("Puesto")
@export var receiver := Vector3(.74,1.16,.63)
@export_range(1, 128) var fragments := 52
@export_range(.3, 2) var size := 1.0
@export_range(0, 2) var particles := 1.0
@export_range(0, 20) var coins := 10
@export_range(0, 2) var celebration := 1.0
@export_range(0, .22) var camera_kick := 0.0
@export_group("Sonido")
@export_range(0, 1) var volume := .83
@export_range(0, .12) var pitch_variation := .035
@export_range(2, 14) var beats_per_second := 8.0
@export_group("Automáticas")
@export_range(.3, 10) var auto_interval := 2.0
@export var show_auto := true

func tier(grams: int, cents: int, capacity: int, earned: int, processed_fraction: float) -> int:
	# Capacity also caps the actual delivery. Sublinear growth keeps full loads meaningful.
	var reference := 100 * pow(maxf(1,capacity/100.0),progression)
	reference *= 1 + .07 * log(1 + earned / 1000.0)
	var mass := grams / reference
	var value := cents * 1000.0 / (reference * maxf(1,reference_cents_per_kg))
	var score := log(1 + .6*mass + .4*value) / log(2) + .18*processed_fraction
	for i in 4:
		if score < thresholds[i]:
			return i
	return 4
