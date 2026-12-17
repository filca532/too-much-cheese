class_name CheeseBlock
extends InteractionTarget

signal completed
signal removed(grams: int)
signal traces
const D = preload("res://data/world.gd")
var block_id := ""
var kind := ""
var golden := false
var locked := false
var restored: CheeseVolume
var pieces: Array[Vector3i] = []
var markers: Array[Vector3i] = []

func configure(id: String) -> void:
	block_id = id
	var b: Dictionary = D.BLOCKS[id]
	kind = b.kind
	var k: Dictionary = D.KINDS[kind]
	grams_per_voxel = k.density
	dimensions = b.size
	voxel_size = D.STEP
	profile = D.profile(b)
	position = b.pos-Vector3(dimensions.x,0,dimensions.z)*voxel_size*.5
	product = D.product(kind,Progression.RAW)
	variety = load("res://art/"+k.material+".tres").duplicate()
	if k.has("rind"):
		variety.set_shader_parameter("base_color",Color(k.rind))
		variety.set_shader_parameter("interior",Color(k.pulp))
@export var dimensions := Vector3i(72, 48, 48)
@export_range(0.01, 0.5) var voxel_size: float = 0.05
@export_range(1, 1000) var grams_per_voxel: int = 1
@export_range(1,100) var stock_count := 1
var stock_index := 1
var keep_clear: Node3D
@export var product: CheeseProduct = preload("res://data/raw.tres")
@export var profile := CheeseProfile.new()
@export_range(4, 32) var chunk_size := 8
@export_range(0.0, 0.25) var update_interval := 0.016
var volume: CheeseVolume
var _task := -1
var _batch: CheeseBatch
var _elapsed := 0.0
var _pending: Array[Vector3i] = []
var _chunks: Dictionary[Vector3i, CheeseChunk] = {}
@export var variety: ShaderMaterial = preload("res://art/emmental.tres")
var flesh: ShaderMaterial
var _skin: ShaderMaterial
var _highlight := 0.0
var _pulse: Tween

func _ready() -> void:
	action = &"extract"
	continuous = true
	prompt = "Clic izq.   ·   Arrancar queso"
	flesh = variety.duplicate()
	flesh.set_shader_parameter("base_color",variety.get_shader_parameter("interior"))
	_skin = variety.duplicate()
	_skin.set_shader_parameter("extent", Vector3(dimensions)*voxel_size)
	_prepare_block()

func set_outline_quality(value: float) -> void:
	_skin.set_shader_parameter("quality", value)

func _prepare_block() -> void:
	_batch = CheeseBatch.new()
	_task = WorkerThreadPool.add_task(_batch.initialize.bind(dimensions, voxel_size, grams_per_voxel, profile, chunk_size, restored))

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)

func updating() -> bool:
	return _batch != null or (volume != null and not volume.dirty.is_empty())

func _process(delta: float) -> void:
	_elapsed += delta
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_pending.assign(_batch.surfaces.keys())
	if _batch:
		# Stage startup over multiple frames. Publish edits atomically across seams.
		var deadline := Time.get_ticks_usec() + 3000
		while not _pending.is_empty():
			var key: Vector3i = _pending.pop_back()
			var surface := _batch.surfaces[key]
			if not _chunks.has(key):
				if surface.indices.is_empty():
					continue
				var chunk := CheeseChunk.new()
				chunk.setup(self, _skin)
				_chunks[key] = chunk
			_chunks[key].apply(surface)
			if _batch.volume:
				_chunks[key].hide()
				_chunks[key].collider.disabled = true
				if Time.get_ticks_usec() >= deadline:
					return
		if _batch.volume:
			# Wait for the player to leave the footprint before publishing the next block.
			if stock_index > 1 and keep_clear:
				var pos := to_local(keep_clear.global_position)
				var bounds := Rect2(Vector2.ZERO,Vector2(dimensions.x,dimensions.z)*voxel_size)
				if bounds.grow(.5).has_point(Vector2(pos.x,pos.z)):
					return
			volume = _batch.volume
			restored = null
			_locate()
			for chunk in _chunks.values():
				chunk.show()
				chunk.collider.disabled = false
		_batch = null
	if volume and volume.remaining == 0 and volume.dirty.is_empty() and stock_index < stock_count:
		stock_index += 1
		volume = null
		_prepare_block()
		return
	if volume and not volume.dirty.is_empty() and _elapsed >= update_interval:
		_elapsed = 0.0
		_batch = CheeseBatch.new()
		for key in volume.dirty:
			_batch.inputs[key] = volume.snapshot(key)
		volume.dirty.clear()
		_task = WorkerThreadPool.add_task(_batch.rebuild)

	if not updating():
		set_process(false)

func _locate() -> void:
	if block_id and volume.remaining*20 < volume.total:
		pieces = volume.fragments() if pieces.is_empty() else pieces.filter(volume.solid)
		markers = volume.islands(pieces)
		focus(false)
		traces.emit()

func focus(active: bool) -> void:
	_highlight = .55 if pieces else (.09 if active else 0.0)
	if _pulse:
		_pulse.kill()
	_skin.set_shader_parameter("glow", _highlight)

func progress() -> float:
	if not volume or volume.total == 0:
		return 0.0
	return 1.0 - float(volume.remaining) / volume.total

func use(point: Vector3, tool: HarvestTool, bag: Inventory, _wallet: Wallet) -> int:
	golden = false
	if not volume or locked:
		return 0
	var power := D.power(tool.power_g,kind,tool.resistance_factor) if kind else tool.power_g
	var amount := volume.carve(to_local(point), tool, mini(power,bag.free_space()))
	if amount:
		_skin.set_shader_parameter("contact",to_local(point))
	return _collect(amount,bag)

func gather(eye: Vector3, tool: HarvestTool, bag: Inventory) -> int:
	golden = false
	if locked or not pieces or not tool.power_g:
		return 0
	var local := to_local(eye)
	var near := pieces.filter(func(p): return local.distance_to((Vector3(p)+Vector3.ONE*.5)*voxel_size) <= tool.gather_reach)
	var power := D.power(tool.power_g,kind,tool.resistance_factor)
	return _collect(volume.sweep(near,mini(power,bag.free_space())),bag)

func _collect(amount: int, bag: Inventory) -> int:
	if amount > 0:
		set_process(true)
		bag.deposit(product, amount)
		_locate()
		removed.emit(amount)
		focus(_highlight > 0.0)
		_skin.set_shader_parameter("impulse", minf(.24,.09+.015*sqrt(amount)))
		_pulse = create_tween()
		_pulse.tween_property(_skin, "shader_parameter/impulse", 0.0, 0.16)
		info_changed.emit()
		if volume.remaining == 0 and stock_index == stock_count:
			completed.emit()
	return amount
