extends Node3D

func _ready() -> void:
	$HUD.bind($Player, $Stall/Market)
	for block: CheeseBlock in [$Large, $Small]:
		block.completed.connect(block.queue_free)
