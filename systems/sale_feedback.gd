extends Node

const Sale = preload("res://systems/sale.gd")
const Profile = preload("res://data/sale_profile.gd")
signal celebrated(point: Vector3, level: int, record: bool)

# At most one running and one pending presentation. Never mutate the receipt.
class Batch:
	var items: Array[Dictionary] = []
	var grams := 0
	var processed := 0
	var cents := 0
	var record := false

	func merge(sale: Sale, significant: bool) -> void:
		grams += sale.grams
		cents += sale.cents
		record = record or significant
		for item in sale.items:
			if item.stage != &"bruto":
				processed += item.grams
			var found := false
			for other in items:
				if other.kind == item.kind and other.stage == item.stage:
					other.grams += item.grams
					found = true
					break
			if not found:
				items.append(item.duplicate())

var profile: Profile
var flow := preload("res://systems/sale_flow.gd").new()
var audio := preload("res://systems/sale_audio.gd").new()
var reward := preload("res://ui/sale_reward.gd").new()
var player: Farmer
var active: Batch
var pending: Batch
var level := 0
var duration := 0.0
var elapsed := 0.0
var auto_left := 0.0
var auto_cents := 0
var preview_sale: Sale
var simulating := false
var repeats := 0
var delay := 0.0

func setup(stall: SaleStall, farmer: Farmer, hud: FarmHUD, config: Profile) -> void:
	player = farmer
	profile = config
	stall.add_child(flow)
	flow.setup(profile)
	add_child(audio)
	audio.setup(profile)
	hud.add_child(reward)
	reward.setup(hud,profile)
	stall.market.completed.connect(receive)

func receive(sale: Sale) -> void:
	if sale.origin != Sale.Origin.MANUAL:
		if profile.show_auto:
			if auto_left <= 0:
				auto_left = profile.auto_interval
			auto_cents += sale.cents
		return
	# Never add preview euros to a live receipt. A real sale takes priority.
	if sale == preview_sale:
		if active and not simulating:
			return
		simulating = true
	elif simulating:
		repeats = 0
		pending = null
		if active:
			flow.advance(1)
			active = null
		simulating = false
	var significant := sale.record and sale.previous_best > 0 and sale.cents-sale.previous_best >= maxi(
		profile.record_min_cents,ceili(sale.previous_best*profile.record_gain))
	if not pending:
		pending = Batch.new()
	pending.merge(sale,significant)
	if not active:
		begin()

func begin() -> void:
	active = pending
	pending = null
	elapsed = 0
	level = profile.tier(active.grams,active.cents,player.bag.capacity,player.progress.earned,
		float(active.processed)/active.grams)
	var seconds := profile.seconds[level] if level < profile.seconds.size() else .6
	duration = maxf(.15,seconds/maxf(.1,profile.speed))
	flow.begin(active.items,active.grams,level,active.record,player)
	reward.begin(level,active.record,player.camera,flow.global_position)
	audio.begin(duration,player.settings.effects)
	advance(0)
	if not simulating and (level >= 2 or active.record):
		celebrated.emit(flow.global_position,level,active.record)

func advance(t: float) -> void:
	flow.advance(t)
	reward.advance(t,active.cents)
	if level >= 3 and not audio.ended and t >= .84:
		player.kick = maxf(player.kick,profile.camera_kick)
	audio.advance(t,active.items,level,active.record)

func _process(delta: float) -> void:
	if repeats > 0:
		delay -= delta
		if delay <= 0:
			delay = .09
			repeats -= 1
			receive(preview_sale)
	if auto_left > 0:
		auto_left -= delta
		if auto_left <= 0:
			reward.show_auto(auto_cents)
			auto_cents = 0
	if not active:
		return
	elapsed += delta
	advance(minf(1,elapsed/duration))
	if elapsed >= duration:
		active = null
		if pending:
			begin()
		elif repeats == 0:
			simulating = false

func preview(product: CheeseProduct, grams: int, cents: int, times: int, record: bool) -> void:
	if OS.is_debug_build():
		preview_sale = Sale.new({product:grams},cents,0,Sale.Origin.MANUAL,flow.global_position,
			1 if record else 0)
		repeats = times
		delay = 0
