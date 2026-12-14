class_name HarvestTool
extends Resource

enum Pattern { SPHERE, BOX }
@export_range(1, 100000) var power_g: int = 250
@export_range(0.01, 3.0) var radius: float = 0.42
@export_range(0.1, 10.0) var reach: float = 3.2
@export_range(0.05, 5.0) var interval: float = 0.4
@export var pattern: Pattern = Pattern.SPHERE
@export var animation: StringName = &"grab"
@export var particles: PackedScene
@export var sound: AudioStream
