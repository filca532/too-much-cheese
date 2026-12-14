class_name CheeseBlock
extends InteractionTarget

signal completed
@export var dimensions := Vector3i(72, 48, 48)
@export_range(0.01, 0.5) var voxel_size: float = 0.05
@export_range(1, 1000) var grams_per_voxel: int = 1
@export var product: CheeseProduct = preload("res://data/raw.tres")
var volume: CheeseVolume
var _chunks: Dictionary[Vector3i, CheeseChunk] = {}
var _skin := ShaderMaterial.new()
var _highlight := 0.0
var _pulse: Tween

func _ready() -> void:
	action = &"extract"
	continuous = true
	prompt = "Clic izq.   ·   Arrancar queso"
	_skin.shader = preload("res://cheese/rind.gdshader")
	volume = CheeseVolume.new(dimensions, voxel_size, grams_per_voxel)
	_refresh()

func _refresh() -> void:
	for key in volume.dirty:
		if not _chunks.has(key):
			var chunk := CheeseChunk.new()
			chunk.setup(self, _skin)
			_chunks[key] = chunk
		_chunks[key].rebuild(volume, key)
	volume.dirty.clear()

func focus(active: bool) -> void:
	_highlight = 0.09 if active else 0.0
	if _pulse:
		_pulse.kill()
	_skin.set_shader_parameter("glow", _highlight)

func progress() -> float:
	return 1.0 - float(volume.remaining) / volume.total

func use(point: Vector3, tool: HarvestTool, bag: Inventory, _wallet: Wallet) -> int:
	var amount := volume.carve(to_local(point), tool, bag.free_space())
	if amount > 0:
		_refresh()
		bag.deposit(product, amount)
		focus(_highlight > 0.0)
		_skin.set_shader_parameter("glow", 0.28)
		_pulse = create_tween()
		_pulse.tween_property(_skin, "shader_parameter/glow", _highlight, 0.16)
		info_changed.emit()
		if volume.remaining == 0:
			completed.emit()
	return amount
