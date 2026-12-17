extends Node3D

@export_enum("Sin líneas", "Suaves", "Definidas") var outlines := 2
@export var sun_shadows := true

const D = preload("res://data/world.gd")
const Territory = preload("res://systems/territory.gd")
const SaleProfile = preload("res://data/sale_profile.gd")
@export var sale_profile: SaleProfile = preload("res://data/sale_feedback.tres")
const Feedback = preload("res://systems/sale_feedback.gd")
var feedback: Feedback
var order_sign: Label3D
var world: Territory
var store := preload("res://systems/save.gd").new()
const Grounds = preload("res://farm/grounds.gd")
var grounds: Grounds
var blocks := {}
var residual := {}
var autosave := 0.0
var pending := false
var persistent := true
const Journal = preload("res://ui/journal.gd")
var journal: Journal

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_J:
			if journal.visible:
				journal.close()
			else:
				journal.open()
			return
		if event.keycode == KEY_F5 and not $Player.modal:
			$HUD._show_notice("Partida guardada" if save_game() else "Revisa el diario",2)
			return
		if event.keycode == KEY_F6:
			outlines = (outlines + 1) % 3
		elif event.keycode == KEY_F7:
			sun_shadows = not sun_shadows
		else:
			return
		_apply_graphics()

func _apply_graphics() -> void:
	var ink: MeshInstance3D = $Player/Camera.get_node_or_null("Ink")
	if not ink:
		ink = MeshInstance3D.new()
		ink.name = "Ink"
		var quad := QuadMesh.new()
		quad.size = Vector2(2,2)
		ink.mesh = quad
		ink.material_override = preload("res://art/ink.tres")
		ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ink.extra_cull_margin = 16384
		$Player/Camera.add_child(ink)
	ink.visible = outlines > 0 and RenderingServer.get_current_rendering_method() == "forward_plus"
	ink.material_override.set_shader_parameter("quality", .48 if outlines == 1 else 1.0)
	for child in get_children():
		if child is CheeseBlock:
			child.set_outline_quality([0.0,0.48,1.0][outlines])
	$Sun.shadow_enabled = sun_shadows

func _ready() -> void:
	var player: Farmer = $Player
	var market: Market = $Stall/Market
	world = Territory.new(player.progress)
	player.position = D.ZONES[world.active].entry
	persistent = not ("--script" in OS.get_cmdline_args() or "-s" in OS.get_cmdline_args() or get_tree().get_script())
	if OS.is_debug_build() and "--phase3-test" in OS.get_cmdline_user_args():
		store.path = "user://phase3-test.sav"
		persistent = true
	if persistent:
		store.load_game(player,world)
		get_tree().auto_accept_quit = false
		var destination: String = D.ZONES[world.active].scene
		if destination != scene_file_path and ResourceLoader.exists(destination):
			set_process_input(false)
			set_physics_process(false)
			get_tree().change_scene_to_file.call_deferred(destination)
			return
	player.hold_unlocked = world.left[D.HOLD_BLOCK] == 0
	player.apply_settings()
	grounds = Grounds.new()
	journal = Journal.new()
	add_child(grounds)
	grounds.setup(world)
	for id in world.blocks(world.active):
		if not world.left[id]:
			continue
		var block: CheeseBlock = preload("res://cheese/block.tscn").instantiate()
		block.configure(id)
		if world.legacy:
			block.grams_per_voxel = 1
		block.name = {"meadow":"Large","mill":"Small"}.get(id,id)
		block.locked = not world.opened.has(id)
		block.restored = world.fields.get(id)
		blocks[id] = block
		block.traces.connect(func(): residual[block.block_id] = block)
		block.removed.connect(_removed.bind(block))
		add_child(block)
	var audio = $Player/Camera/Hands.foley
	world.passive_acquired.connect(func(_id): get_tree().create_timer(.38).timeout.connect(audio.cue.bind("gift")))
	world.finished.connect(func(_id): audio.cue("finish"))
	world.awarded.connect(func(_id): audio.cue("zone"))
	world.unlocked.connect(_unlock)
	world.finished.connect(_finish)
	world.awarded.connect(_reward)
	if world.delivery_left():
		_queue_delivery()
	player.progress.purchased.connect(request_save)
	_apply_graphics()
	$HUD.bind(player, market)
	market.sold.connect(player.progress.record)
	feedback = Feedback.new()
	add_child(feedback)
	feedback.setup($Stall,player,$HUD,sale_profile)
	market.completed.connect(func(sale):
		if sale.record:
			request_save())
	player.progress.updated.connect(func():
		var stats := player.progress.stats()
		market.bonus_percent = stats.bonus
		market.processed_bonus = stats.processed
		market.full_bonus = stats.full
	)
	player.progress.updated.emit()
	add_child(journal)
	journal.bind(player,$HUD)
	if store.message:
		$HUD._show_notice(store.message,6)
	var shop := preload("res://ui/shop.gd").new()
	add_child(shop)
	shop.bind(player,$HUD)
	$Tools.shopping.connect(shop.open)
	var skills := preload("res://ui/skills.gd").new()
	add_child(skills)
	skills.bind(player,$HUD)
	$Shop.shopping.connect(skills.open)
	if OS.is_debug_build():
		var dev = load("res://ui/debug.gd").new()
		add_child(dev)
		dev.bind(player,$HUD)
		market.sold.connect(dev.record)

func _removed(n: int, block: CheeseBlock) -> void:
	var id := block.block_id
	world.fields[id] = block.volume
	var previous: int = world.left[id]
	if world.remove(id,n) and D.DISCOVERIES.has(id):
		var secret: Dictionary = D.DISCOVERIES[id]
		var threshold := roundi(block.volume.total*(1.0-secret.fraction))
		if previous > threshold and world.left[id] <= threshold:
			$HUD.banner(secret.name,"Hallazgo en "+D.BLOCKS[id].name,"star")
			$Player/Camera/Hands.foley.cue("gold")
			block.golden = true
			request_save()

func _unlock(id: String) -> void:
	if blocks.has(id):
		blocks[id].locked = false
		grounds.update_sign(id,world)
	request_save()

func _reward(id: String) -> void:
	if id == "blueprint":
		_queue_delivery.call_deferred()
	if id == "workshop" and world.active == "farm":
		grounds.set_workshop(true)
		$HUD.banner("Taller del poblado abierto","Visita la casa del tejado rojo","star")
	request_save()

func _queue_delivery() -> void:
	if world.active != "farm" or blocks.has("delivery") or not world.delivery_left():
		return
	var center := D.DELIVERY_POS
	if not order_sign:
		order_sign = grounds.sign_at(center+Vector3.UP*1.95,"")
		var table := grounds.body(center)
		Geometry.box(table,Vector3.DOWN*.275,Vector3(2.6,.55,2.52),Geometry.P.WOOD,true)
	var sign_board := order_sign
	sign_board.text = "Pedidos · Despeja la mesa para recibir la siguiente rueda"
	while $Player.position.distance_to(center) < 2.1:
		await get_tree().physics_frame
	var block: CheeseBlock = preload("res://cheese/block.tscn").instantiate()
	block.configure(D.DELIVERY_BLOCK)
	block.position += center-D.BLOCKS[D.DELIVERY_BLOCK].pos
	block.set_meta("order",true)
	block.restored = world.fields.get("delivery")
	blocks.delivery = block
	block.traces.connect(func(): residual.delivery = block)
	block.removed.connect(_delivery_removed.bind(block))
	add_child(block)
	block.set_outline_quality([0.0,0.48,1.0][outlines])
	sign_board.text = "Parmesano · Pedido %d de %d" % [1+floori(float(world.delivered_g)/D.DELIVERY_MASS),D.DELIVERY_COUNT]

func _delivery_removed(n: int, block: CheeseBlock) -> void:
	world.fields.delivery = block.volume
	if not world.take_delivery(n) or block.volume.remaining:
		return
	residual.erase("delivery")
	$HUD.guide(Vector3.ZERO,INF)
	blocks.erase("delivery")
	block.queue_free()
	if world.delivery_left():
		_queue_delivery.call_deferred()
	else:
		order_sign.text = "Pedidos completados"
	request_save()

func _finish(id: String) -> void:
	var just_unlocked: bool = not $Player.hold_unlocked and id == D.HOLD_BLOCK
	if just_unlocked:
		$Player.hold_unlocked = true
		$Player.apply_settings()
	var b: Dictionary = D.BLOCKS[id]
	var gift: Dictionary = D.GIFTS[b.passive]
	residual.erase(id)
	if residual.is_empty():
		$HUD.guide(Vector3.ZERO,INF)
	if blocks.has(id):
		blocks[id].queue_free()
		blocks.erase(id)
	if world.active != b.zone:
		request_save()
		return
	grounds.update_sign(id,world)
	var burst := preload("res://tools/crumbs.tscn").instantiate()
	add_child(burst)
	burst.position = b.pos+Vector3.UP*.45
	burst.amount = maxi(1,roundi(28*float($Player.settings.particles)))
	burst.visible = $Player.settings.particles > 0
	burst.lifetime = 1.15
	burst.finished.connect(burst.queue_free)
	burst.emitting = true
	var zone: Dictionary = D.ZONES[b.zone]
	var extra: String = zone.prize if world.rewards.has(zone.reward) else "%s · %d %%" % [zone.name,world.progress(b.zone)*100]
	if just_unlocked:
		extra = "Mantén el clic para extraer" if $Player.probe.continuous_enabled else "Clic continuo disponible en Ajustes"
	elif id == "meadow" and not $Player.hold_unlocked:
		extra = "Clic continuo al completar el Cheddar del Henil"
	$HUD.banner(b.name+"   ·   "+gift.name,gift.effect+"   /   "+extra,gift.icon)
	if b.zone == "farm" and world.delivery_left():
		$HUD._show_notice("Pedidos de parmesano detrás del Molino",6)
	request_save()

func request_save() -> void:
	if persistent and not pending and not store.protected:
		pending = true
		save_game.call_deferred()

func save_game(explicit := false) -> bool:
	pending = false
	autosave = 0
	if not persistent:
		return false
	var ok := store.write($Player,world,explicit)
	if not ok:
		$HUD._show_notice("No se pudo guardar",3)
	return ok

func travel(zone: String) -> void:
	if zone not in D.ZONES[world.active].links or not world.opened.has(zone):
		return
	var z: Dictionary = D.ZONES[zone]
	if not z.scene or not ResourceLoader.exists(z.scene):
		return
	var previous := world.active
	var origin: Vector3 = $Player.position
	world.active = zone
	$Player.position = z.entry
	if not save_game():
		world.active = previous
		$Player.position = origin
		journal.notice.text = "Guarda la partida antes de viajar."
		return
	persistent = false
	get_tree().change_scene_to_file(z.scene)

func restart(fresh: bool) -> void:
	if fresh:
		var player: Farmer = $Player
		var initial := Territory.new(Progression.new(player.progress.base_capacity,player.progress.walk,player.progress.sprint))
		var clean: Farmer = preload("res://player/player.tscn").instantiate()
		add_child(clean)
		clean.position = D.ZONES[initial.active].entry
		var ok := persistent and store.write(clean,initial,true)
		clean.queue_free()
		if not ok:
			journal.notice.text = "No se pudo crear la partida"
			return
	persistent = false
	get_tree().reload_current_scene()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and persistent and world:
		if not store.protected:
			save_game()
		get_tree().quit()

func _physics_process(delta: float) -> void:
	world.seconds += delta
	autosave += delta
	if autosave > 60:
		autosave = 0
		request_save()
	if not residual:
		return
	var player: Farmer = $Player
	var eye := player.camera.global_position
	var nearest := INF
	var point := Vector3.ZERO
	var chosen: CheeseBlock
	for block: CheeseBlock in residual.values():
		for marker in block.markers:
			var pos := block.to_global((Vector3(marker)+Vector3.ONE*.5)*block.voxel_size)
			var distance := eye.distance_to(pos)
			if distance < nearest:
				nearest = distance
				chosen = block
				point = pos
	$HUD.guide(point,nearest)
	var probe := player.probe
	if chosen and player.controls_active and not Input.is_action_pressed("process_cheese") and probe.input_enabled and probe._cooldown <= .00001 and Input.is_physical_key_pressed(KEY_F):
		var tool := probe.tool
		var n := chosen.gather(eye,tool,player.bag)
		if n:
			probe._cooldown = tool.interval
			probe.source_block = chosen
			probe.harvested.emit(tool,point,n)
			if residual.is_empty():
				$HUD.guide(point,INF)
