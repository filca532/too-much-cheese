class_name Progression
extends RefCounted

signal updated
signal purchased
const TREE = preload("res://data/catalog.tres")
static var CATALOG: Array[Upgrade] = TREE.all_items()
static var BY_ID := index_catalog()
const ZERO := {"sprint_pct":0.0,"width_pct":0.0,"resist_pct":0.0,"grate_move_pct":0.0,
	"gather_m":0.0,"power_pct":0.0, "rate_pct":0.0, "move_pct":0.0, "reach_m":0.0,
	"capacity_g":0.0, "sale_pct":0.0, "processed_pct":0.0, "discount_pct":0.0,
	"batch_g":0.0, "cut_pct":0.0, "grate_pct":0.0, "radius_pct":0.0, "depth_pct":0.0,
	"work_move_pct":0.0, "counter_m":0.0, "full_pct":0.0}
const HANDS = preload("res://tools/hands.tres")
const RAW = preload("res://data/raw.tres")
var errors: PackedStringArray
var levels := {}
var earned := 0
var equipped := "hands"
var passive := {}
var temporary := {}
var dev_prices := 1.0
var automation := {}
var stars := {}
var tracks := {}
var base_capacity: int
var walk: float
var sprint: float

func _init(capacity: int, speed: float, running: float) -> void:
	errors = validate(CATALOG)
	for star in TREE.constellations:
		if not star or star.get_script() != preload("res://data/constellation.gd"):
			continue
		stars[star.id] = star
		for id in star.nodes:
			var u := find(id)
			if u:
				if not tracks.has(u.track):
					tracks[u.track] = []
				tracks[u.track].append(u)
	errors.append_array(validate_atlas(TREE.constellations,CATALOG))
	for problem in errors:
		push_error(problem)
	base_capacity = capacity
	walk = speed
	sprint = running

func level(id: String) -> int:
	return levels.get(id, 0)

func record(cents: int) -> void:
	earned += cents
	updated.emit()

static func validate(items: Array) -> PackedStringArray:
	var issues := PackedStringArray()
	var pending := {}
	for u: Upgrade in items:
		if not u or u.id.is_empty() or u.id == "hands" or pending.has(u.id):
			issues.append("Identificador duplicado o inválido")
			continue
		pending[u.id] = u
		if not u.visible:
			issues.append("Inaccesible por visibilidad · "+u.id)
		if u.base_cents <= 0 or mini(u.reveal_cents,u.required_cents) < 0:
			issues.append("Precio o umbral inválido · "+u.id)
		if (u.tool != null) != u.modifiers.is_empty():
			issues.append("Efecto incompatible · "+u.id)
		for key in u.modifiers:
			var v := u.modifiers[key]
			if not ZERO.has(key) or not is_finite(v) or v <= 0 or (key.ends_with("_g") and v != floor(v)):
				issues.append("Modificador incompatible · "+u.id+" / "+key)
	var reached := {}
	for id in pending:
		for dep in pending[id].dependencies:
			if not pending.has(dep):
				issues.append("Dependencia inexistente · "+id+" / "+dep)
			elif pending[id].tool and not pending[dep].tool:
				issues.append("Una herramienta requiere una habilidad · "+id)
	while not pending.is_empty():
		var count := pending.size()
		for id in pending.keys():
			var u: Upgrade = pending[id]
			if u.dependencies.all(func(dep): return reached.has(dep)):
				reached[id] = true
				pending.erase(id)
		if pending.size() == count:
			issues.append("Ciclo o habilidades inaccesibles · "+", ".join(pending.keys()))
			break
	return issues

const SCOPES := {
	"global":["capacity_g","gather_m","counter_m","move_pct","sprint_pct","work_move_pct"],
	"commerce":["sale_pct","processed_pct","discount_pct","full_pct"],
	"hands":["power_pct","reach_m","rate_pct","radius_pct"]
}

static func validate_atlas(atlas: Array, items: Array) -> PackedStringArray:
	var issues := PackedStringArray()
	var by_id := {}
	for item in items:
		if item:
			by_id[item.id] = item
	var ids := {}
	var assigned := {}
	var places := []
	for star in atlas:
		if not star or star.get_script() != preload("res://data/constellation.gd"):
			issues.append("Recurso de constelación inválido")
			continue
		for key in [star.id,star.center_id]:
			if not key or ids.has(key) or (by_id.has(key) and key != star.tool_id):
				issues.append("Centro o constelación inválida · "+key)
			ids[key] = true
		for pos: Vector2 in places:
			var delta: Vector2 = (pos-star.atlas_position).abs()
			if delta.x < 350 and delta.y < 275:
				issues.append("Estrellas superpuestas · "+star.id)
		places.append(star.atlas_position)
		var tool: Upgrade = by_id.get(star.tool_id)
		if star.tool_id and (not tool or not tool.tool or star.required_cents > 0):
			issues.append("Herramienta inaccesible · "+star.id)
		if not star.icon or star.required_cents < 0 or not star.atlas_position.is_finite() or (star.mastery and not star.nodes.has(star.mastery)):
			issues.append("Datos de constelación inválidos · "+star.id)
		var positions := [Vector2.ZERO]
		var last := {}
		var roots := 0
		for key in star.nodes:
			var u: Upgrade = by_id.get(key)
			if not u or u.tool or u.constellation != star.id or assigned.has(key) or not u.icon:
				issues.append("Nodo inválido · "+key)
				continue
			assigned[key] = true
			var allowed: Array = SCOPES.get(u.scope,[])
			if star.tool_id:
				allowed = []
				if tool and tool.tool and u.scope == star.tool_id:
					if tool.tool.power_g:
						allowed.append_array(SCOPES.hands+["resist_pct"])
						if tool.tool.pattern == HarvestTool.Pattern.SLICE:
							allowed.append_array(["width_pct","depth_pct"])
					if tool.tool.batch_g:
						allowed.append("batch_g")
						if u.scope == "knife":
							allowed.append("cut_pct")
						if u.scope == "grater":
							allowed.append_array(["grate_pct","grate_move_pct"])
			if u.scope != star.scope or not u.modifiers.keys().all(func(k): return k in allowed):
				issues.append("Ámbito incompatible · "+key)
			if u.track == key:
				if u.dependencies.is_empty():
					roots += 1
				for point: Vector2 in positions:
					var d := (u.position-point).abs()
					if not u.position.is_finite() or (d.x < 108 and d.y < 106):
						issues.append("Posición superpuesta · "+key)
				positions.append(u.position)
			elif not last.has(u.track) or u.dependencies != [last[u.track]]:
				issues.append("Rango inaccesible · "+key)
			last[u.track] = key
			var depth := 1
			for dep in u.dependencies:
				if dep not in star.nodes or not by_id.has(dep):
					issues.append("Dependencia externa · "+key)
				else:
					depth = maxi(depth,by_id[dep].depth+int(by_id[dep].track != u.track))
			if depth != u.depth:
				issues.append("Profundidad inválida · "+key)
		if roots < 3 or roots > 6:
			issues.append("Número de ramas inválido · "+star.id)
	for u in items:
		if u and not u.tool and not assigned.has(u.id):
			issues.append("Sin constelación · "+u.id)
	return issues

func unlocked(star: Resource) -> bool:
	return earned >= star.required_cents and (not star.tool_id or level(star.tool_id) > 0)

func shown(u: Upgrade) -> bool:
	if not u.tool and (not stars.has(u.constellation) or not unlocked(stars[u.constellation])):
		return false
	if level(u.id):
		return true
	return u.visible and earned >= u.reveal_cents and (u.tool != null or u.dependencies.is_empty() or u.dependencies.any(func(id): return level(id) > 0))

func lock(u: Upgrade) -> String:
	var pending := PackedStringArray()
	if not u.tool and not unlocked(stars[u.constellation]):
		pending.append("Desbloquea "+stars[u.constellation].title)
	for id in u.dependencies:
		if not level(id):
			var parent := find(id)
			pending.append(parent.title if parent else id)
	var threshold := maxi(u.required_cents,u.reveal_cents)
	if earned < threshold:
		pending.append("Vende %.2f € más" % ((threshold-earned)*.01))
	return ", ".join(pending)

func available(u: Upgrade) -> bool:
	return errors.is_empty() and CATALOG.has(u) and not level(u.id) and shown(u) and lock(u).is_empty()

func price(u: Upgrade) -> int:
	var cost := u.base_cents*dev_prices if OS.is_debug_build() else float(u.base_cents)
	if not u.tool:
		return maxi(1,roundi(cost))
	return maxi(1,roundi(cost*(1.0-modifiers().discount_pct*.01)))

func buy(u: Upgrade, wallet: Wallet) -> bool:
	if not available(u) or u.base_cents <= 0:
		return false
	var cost := price(u)
	if wallet.cents < cost:
		return false
	# Reserve ownership before Wallet emits its synchronous changed signal.
	levels[u.id] = 1
	if u.tool:
		equipped = u.id
	wallet.spend(cost)
	updated.emit()
	purchased.emit()
	return true

static func index_catalog() -> Dictionary:
	var index := {}
	for u in CATALOG:
		if u:
			index[u.id] = u
	return index

static func find(id: String) -> Upgrade:
	return BY_ID.get(id)

func equip(id: String) -> bool:
	if id != "hands" and (not level(id) or not find(id).tool):
		return false
	equipped = id
	updated.emit()
	return true

func modifiers(extra: Upgrade = null, slot := "") -> Dictionary:
	var m := ZERO.duplicate()
	var target := equipped if slot.is_empty() else slot
	var sources := [passive,temporary,automation]
	for u in CATALOG:
		if u.scope in ["global","commerce",target] and (level(u.id) or extra == u):
			sources.append(u.modifiers)
	for source in sources:
		for key in source:
			m[key] += source[key]
	m.discount_pct = minf(10,m.discount_pct)
	return m

func ticks(seconds: float) -> float:
	var hz := Engine.physics_ticks_per_second
	return ceilf(seconds*hz-.00001)/hz

func stats(extra: Upgrade = null, slot := "") -> Dictionary:
	var id := equipped if slot.is_empty() else slot
	var base: HarvestTool = HANDS if id == "hands" else find(id).tool
	var t: HarvestTool = base.duplicate()
	var m := modifiers(extra,id)
	var scale_g := base.strength_scale_g if base.strength_scale_g else base.power_g
	t.power_g = base.power_g + roundi(scale_g*m.power_pct*.01)
	var power := float(t.power_g)/base.power_g if base.power_g else 1.0
	t.radius = base.radius*pow(power,1.0/3.0)*(1.0+m.radius_pct*.01)
	t.gather_reach += m.gather_m
	t.width = 1.0+m.width_pct*.01
	t.resistance_factor *= maxf(0,1.0-m.resist_pct*.01)
	t.depth = 1.0+m.depth_pct*.01
	t.interval = ticks(base.interval/(1.0+m.rate_pct*.01))
	t.reach = base.reach+m.reach_m
	if base.batch_g:
		t.batch_g += roundi(m.batch_g)
		var rate: float = m.cut_pct if id == "knife" else m.grate_pct if id == "grater" else 0
		t.seconds = ticks(base.seconds/(1.0+rate*.01))
	var factor := minf(1.35,1.0+m.move_pct*.01)
	return {"tool":t, "capacity":base_capacity+roundi(m.capacity_g), "speed":walk*factor,
		"sprint":sprint*minf(1.5,factor+m.sprint_pct*.01), "bonus":roundi(m.sale_pct), "processed":roundi(m.processed_pct),
		"work_move":minf(1.0,(m.work_move_pct+m.grate_move_pct)*.01), "counter":m.counter_m, "full":roundi(m.full_pct)}
