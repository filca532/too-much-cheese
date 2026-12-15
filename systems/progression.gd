class_name Progression
extends RefCounted

signal updated
signal purchased
const TREE = preload("res://data/catalog.tres")
static var CATALOG: Array[Upgrade] = TREE.all_items()
const ZERO := {"power_pct":0.0, "rate_pct":0.0, "move_pct":0.0, "reach_m":0.0,
	"capacity_g":0.0, "sale_pct":0.0, "processed_pct":0.0, "discount_pct":0.0,
	"batch_g":0.0, "cut_pct":0.0, "grate_pct":0.0, "radius_pct":0.0, "depth_pct":0.0,
	"work_move_pct":0.0, "counter_m":0.0, "full_pct":0.0}
const HANDS = preload("res://tools/hands.tres")
const RAW = preload("res://data/raw.tres")
var errors: PackedStringArray
var levels := {}
var earned := 0
var hand_grams := 0
var equipped := "hands"
var passive := {}
var temporary := {}
var robots := {}
var base_capacity: int
var walk: float
var sprint: float

func _init(capacity: int, speed: float, running: float) -> void:
	errors = validate(CATALOG)
	for problem in errors:
		push_error(problem)
	base_capacity = capacity
	walk = speed
	sprint = running

func level(id: String) -> int:
	return levels.get(id, 0)

func practice(grams: int) -> void:
	var previous := HANDS.practice_bonus(hand_grams)
	hand_grams += maxi(0,grams)
	if HANDS.practice_bonus(hand_grams) != previous:
		updated.emit()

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
			elif pending[dep].tool and not pending[id].tool:
				issues.append("Dependencia fuera del árbol · "+id)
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

func shown(u: Upgrade) -> bool:
	return u.visible and earned >= u.reveal_cents and (u.tool != null or u.dependencies.is_empty() or u.dependencies.any(func(id): return level(id) > 0))

func lock(u: Upgrade) -> String:
	var pending := PackedStringArray()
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
	if not u.tool:
		return u.base_cents
	return maxi(1,roundi(u.base_cents*(1.0-modifiers().discount_pct*.01)))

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

static func find(id: String) -> Upgrade:
	for u in CATALOG:
		if u.id == id:
			return u
	return null

func equip(id: String) -> bool:
	if id != "hands" and (not level(id) or not find(id).tool):
		return false
	equipped = id
	updated.emit()
	return true

func modifiers(extra: Upgrade = null) -> Dictionary:
	var m := ZERO.duplicate()
	var sources := [passive,temporary,robots]
	for u in CATALOG:
		if level(u.id) or extra == u:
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
	var m := modifiers(extra)
	var scale_g := base.strength_scale_g if base.strength_scale_g else base.power_g
	t.power_g = base.power_g + base.practice_bonus(hand_grams) + roundi(scale_g*m.power_pct*.01)
	var power := float(t.power_g)/base.power_g if base.power_g else 1.0
	t.radius = base.radius*pow(power,1.0/3.0)*(1.0+m.radius_pct*.01)
	t.depth = 1.0+m.depth_pct*.01
	t.interval = maxf(.2,ticks(base.interval/(1.0+m.rate_pct*.01)))
	t.reach = minf(4.2,base.reach+m.reach_m)
	if base.batch_g:
		t.batch_g += roundi(m.batch_g)
		var rate: float = m.cut_pct if id == "knife" else m.grate_pct if id == "grater" else 0
		t.seconds = ticks(base.seconds/(1.0+rate*.01))
	var factor := minf(1.35,1.0+m.move_pct*.01)
	return {"tool":t, "capacity":base_capacity+roundi(m.capacity_g), "speed":walk*factor,
		"sprint":sprint*factor, "bonus":roundi(m.sale_pct), "processed":roundi(m.processed_pct),
		"work_move":minf(1.0,m.work_move_pct*.01), "counter":m.counter_m, "full":roundi(m.full_pct)}
