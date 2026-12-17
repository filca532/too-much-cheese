extends Resource

@export var id: String
@export var title: String
@export_multiline var description: String
@export var icon: Texture2D
@export var tint: Color
@export var atlas_position: Vector2
@export var center_id: String
@export var scope: String
@export var tool_id: String
@export var required_cents := 0
@export var hide_locked := false
@export var mastery: String
@export var nodes: Array[String] = []
