class_name CheeseBatch
extends RefCounted

var volume: CheeseVolume
var inputs: Dictionary[Vector3i, Dictionary] = {}
var surfaces: Dictionary[Vector3i, CheeseSurface] = {}

func initialize(size: Vector3i, step: float, grams: int, profile: CheeseProfile, side: int, restored: CheeseVolume = null) -> void:
	volume = restored if restored else CheeseVolume.new(size, step, grams, profile, side)
	for key in volume.dirty:
		_build(key, volume.snapshot(key))
	volume.dirty.clear()

func rebuild() -> void:
	for key in inputs:
		_build(key, inputs[key])

func _build(key: Vector3i, snapshot: Dictionary) -> void:
	var surface := CheeseSurface.new()
	surface.build(snapshot)
	surfaces[key] = surface
