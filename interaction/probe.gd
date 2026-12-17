class_name InteractionProbe
extends RayCast3D

signal focused(target: InteractionTarget)
signal harvested(tool: HarvestTool, point: Vector3, amount: int)
@export var tool: HarvestTool
@export var reach: float = 1.8
var continuous_enabled := false
var source_block: CheeseBlock
var counter_bonus := 0.0
var bag: Inventory
var wallet: Wallet
var target: InteractionTarget
var wait_release: bool = false
var input_enabled: bool = true
var _cooldown: float = 0.0

func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	target_position = Vector3.FORWARD * maxf(reach + counter_bonus, tool.reach)
	force_raycast_update()
	var hit := get_collider() as InteractionTarget
	if hit:
		var extracting := hit.action == &"extract"
		var limit := tool.reach if extracting else reach + counter_bonus
		if global_position.distance_to(get_collision_point()) > limit or (extracting and tool.power_g == 0):
			hit = null
	if hit != target:
		_set_target(hit)
	if wait_release:
		wait_release = Input.is_action_pressed(&"extract")
		return
	if not target or not input_enabled:
		return
	var pressed := Input.is_action_just_pressed(target.action)
	if target.continuous:
		pressed = (pressed or continuous_enabled and Input.is_action_pressed(target.action)) and _cooldown <= 0.00001
	if pressed:
		var point := get_collision_point()
		tool.orientation = target.global_basis.inverse() * global_basis
		var result := target.use(point, tool, bag, wallet)
		if target.action == &"extract" and result > 0:
			_cooldown = tool.interval
			source_block = target as CheeseBlock
			harvested.emit(tool, point, result)

func _set_target(next: InteractionTarget) -> void:
	if target:
		target.tree_exiting.disconnect(_clear_target)
		target.focus(false)
	target = next
	if target:
		target.tree_exiting.connect(_clear_target)
		target.focus(true)
	focused.emit(target)

func _clear_target() -> void:
	_set_target(null)
