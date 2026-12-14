class_name InteractionTarget
extends StaticBody3D

signal info_changed
@export var prompt: String = ""
@export var action: StringName = &"interact"
@export var continuous: bool = false

func focus(_active: bool) -> void:
	pass

func progress() -> float:
	return -1.0

func use(_point: Vector3, _tool: HarvestTool, _bag: Inventory, _wallet: Wallet) -> int:
	return 0
