extends SceneTree

# The farm disables campaign persistence for scripted runs.
func _initialize() -> void:
	change_scene_to_file("res://farm/farm.tscn")
