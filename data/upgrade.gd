class_name Upgrade
extends Resource

@export var id: String
@export var title: String
@export_multiline var description: String
@export var icon: Texture2D
@export var category: String
@export var position: Vector2
@export var base_cents: int
@export var modifiers: Dictionary[String, float] = {}
@export var visible := true
@export var reveal_cents := 0
@export var required_cents := 0
@export var dependencies: Array[String] = []
@export var special := false
@export var tool: HarvestTool

@export var constellation: String
@export var scope: String
@export var track: String
@export var depth: int
