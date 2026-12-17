extends SceneTree

const D = preload("res://data/world.gd")
const Territory = preload("res://systems/territory.gd")
const PROFILES = ["Casual","Equilibrado","Optimizador","Bloques","Herramientas","Personaje","Solo manos","Ineficiente","Comercio","Transporte","Agilidad","Manos"]
var audit := OS.get_cmdline_user_args().has("--audit")
var opening_only := false
var samples := []
var active_cycle := {}
var manual_hits := 0
var world: Territory
var current: String
var stall: Vector3
var milestones: Dictionary
var horizon := 1800.0
var farm_only := OS.get_cmdline_user_args().has("--farm-only")
var p: Progression
var wallet := Wallet.new()
var profile: int
const TARGET_SECONDS := 5 * 3600
var time: float
var activities: Dictionary
var minutes: Array
var purchases: Array
var gaps: Array
var unlocks: Dictionary
var stock: int
var initial: int
var on_field := 0
var processed: Dictionary
var invested: int
var trips: int
var gap_start: float
var distance_m: float

func _initialize() -> void:
	var scene := preload("res://farm/farm.tscn").get_state()
	var player: Farmer = preload("res://player/player.tscn").instantiate()
	# Read the route without creating the farm's unmounted HUD and journal.
	for i in scene.get_node_count():
		if scene.get_node_name(i) == &"Stall":
			for j in scene.get_node_property_count(i):
				if scene.get_node_property_name(i,j) == &"position":
					stall = scene.get_node_property_value(i,j)
				elif scene.get_node_property_name(i,j) == &"transform":
					stall = scene.get_node_property_value(i,j).origin
	if stall == Vector3.ZERO:
		push_error("No se encontró el puesto de venta")
		player.free()
		wallet.free()
		quit(1)
		return
	for b in D.BLOCKS.values():
		var mass := CheeseVolume.new(b.size,D.STEP,D.KINDS[b.kind].density,D.profile(b)).total
		assert(mass == b.grams)
		on_field += mass
	initial = on_field + (0 if farm_only else D.DELIVERY_COUNT*D.DELIVERY_MASS)
	if audit:
		var summary := {}
		for i in [0,1,2,4,7,8,9,10,11]:
			profile = i
			p = Progression.new(player.get_node("Inventory").capacity,player.speed,player.sprint_speed)
			horizon = 7200
			simulate()
			assert(samples.size() == 9)
			if farm_only and (stock or not unlocks.has("grater")):
				push_error("Objetivo no alcanzado en dos horas: "+PROFILES[i])
			var ten: Dictionary = samples[3]
			if farm_only:
				assert(ten.hands_g < 40 and ten.done.size() < 3 and not stock)
				summary[PROFILES[i]] = {"manual_hits":manual_hits,"hold_s":roundi(milestones.hold),"hands_10min_g":ten.hands_g,"blocks_10min":ten.done.size(),
					"knife_s":roundi(unlocks.knife),"grater_s":roundi(unlocks.grater),
					"last_block_s":roundi(milestones.blueprint),"trips":trips,"grated_g":processed.grated,
					"gross_cents":p.earned,"remaining_cents":wallet.cents}
			var goals := milestones.values()
			for buy in purchases:
				goals.append(buy.at_s)
			goals.sort()
			for sample in samples:
				sample.next_goal_s = null
				for at in goals:
					if at > sample.minute*60:
						sample.next_goal_s = at-sample.minute*60
						break
			var report := {"minutes":samples,"events_s":milestones,"tools_s":unlocks,"trips":trips,"processed_g":processed,"purchases":purchases,"stock_g":stock,"activities":activities}
			var file := FileAccess.open("res://.godot/atlas_"+PROFILES[i]+".json",FileAccess.WRITE)
			if not file:
				push_error("Error escribiendo auditoría")
				quit(1)
				return
			file.store_string(JSON.stringify(report,"  ")+"\n")
			file.close()
		if farm_only:
			var output := FileAccess.open("res://tests/atlas.json",FileAccess.WRITE)
			output.store_string(JSON.stringify(summary,"  ")+"\n")
			output.close()
		player.free()
		wallet.free()
		quit()
		return
	for duration in [1800.0,float(TARGET_SECONDS)]:
		if farm_only and duration < TARGET_SECONDS:
			continue
		horizon = duration
		var report := {}
		for i in PROFILES.size():
			profile = i
			p = Progression.new(player.get_node("Inventory").capacity,player.speed,player.sprint_speed)
			report[PROFILES[i]] = simulate()
			if horizon == 1800 and OS.get_cmdline_user_args().has("--compare-start"):
				check_opening(player)
		var path := "res://.godot/atlas-campaign.json" if horizon == TARGET_SECONDS else "res://.godot/atlas-progression.json"
		if farm_only:
			path = "res://.godot/atlas-farm.json"
		var file := FileAccess.open(path,FileAccess.WRITE)
		if not file:
			push_error("No se pudo guardar "+path)
			quit(1)
			return
		file.store_string(JSON.stringify(report,"\t",true,false)+"\n")
		file.close()
	player.free()
	wallet.free()
	quit()

# Compare every purchase up to and including the original capstone in the same world.
func check_opening(player: Farmer) -> void:
	var expanded := purchases.duplicate()
	opening_only = true
	p = Progression.new(player.get_node("Inventory").capacity,player.speed,player.sprint_speed)
	simulate()
	opening_only = false
	var compared := 0
	for event in purchases:
		if compared < expanded.size() and p.find(expanded[compared].id) not in p.TREE.items:
			break
		assert(compared < expanded.size())
		var actual: Dictionary = expanded[compared]
		assert(event.id == actual.id and event.cost == actual.cost and is_equal_approx(event.at_s,actual.at_s))
		compared += 1
		if event.id == "master":
			break
	print("PASS opening ",PROFILES[profile]," · ",compared," purchases")

func advance(activity: String, seconds: float) -> bool:
	var until := time + seconds
	var step := minf(until,horizon)-time
	if audit and current:
		for minute in [1,3,5,10,15,20,30,45,60]:
			var elapsed: float = minute*60-time
			if elapsed < 0 or elapsed >= step:
				continue
			var g := initial-stock
			if activity == "extract":
				g += active_cycle.yields_g[floori(elapsed/active_cycle.seconds_per_hit)]
			var prev: Dictionary = samples.back() if samples else {"g":0,"minute":0}
			var stats := p.stats(null,"knife" if p.level("knife") else "hands")
			var t: HarvestTool = stats.tool
			var walking: float = activities.get("walk",0)+activities.get("return",0)
			if activity in ["walk","return"]:
				walking += elapsed
			samples.append({"minute":minute,"cents":wallet.cents,"gross_cents":p.earned,"g":g,
				"g_min":float(g-prev.g)/(minute-prev.minute),"capacity":stats.capacity,
				"hands_g":p.stats(null,"hands").tool.power_g, "power":D.power(t.power_g,D.BLOCKS[current].kind,t.resistance_factor) if stock else 0,
				"tools":unlocks.keys(),"skills":p.levels.keys().filter(func(id): return not p.find(id).tool),
				"done":world.blocks("farm").filter(func(id): return not world.left[id]),
				"trips":trips,"walk_s":walking})
	activities[activity] = activities.get(activity,0.0)+step
	time += step
	return until <= horizon

func plan(extra: Upgrade = null, remaining := 2147483647) -> Dictionary:
	var kind: String = D.BLOCKS[current].kind
	var knife: HarvestTool = p.stats(extra,"knife").tool
	var grating := p.stats(extra,"grater")
	var grater: HarvestTool = grating.tool
	var can_cut := p.level("knife") > 0 or extra == p.find("knife")
	var can_grate := p.level("grater") > 0 or extra == p.find("grater")
	var s := p.stats(extra,"knife" if can_cut else "hands")
	var tool: HarvestTool = s.tool
	var grams := mini(s.capacity,remaining)
	var yields_g := PackedInt32Array([0])
	var collected := 0
	while collected < grams:
		collected += D.power(tool.power_g,kind,tool.resistance_factor)
		yields_g.append(mini(grams,collected))
	var hits := yields_g.size()-1
	var travel: float = maxf(0.0,distance_m*(1.4 if profile == 0 else 1.08)-s.counter)/(s.sprint if profile == 2 else s.speed)
	var harvest: float = hits*tool.interval*(1.55 if profile == 0 else 1.08 if profile == 2 else 1.25)
	var aim: float = (3.5 if profile == 0 else .8 if profile == 2 else 2.0)*Progression.HANDS.reach/tool.reach
	var sale := 2.4 if profile == 0 else .65 if profile == 2 else 1.4
	var duration: float = harvest + aim + travel*2 + sale
	var best := {"yields_g":yields_g,"seconds_per_hit":harvest/hits,"rates":{},"rate":0.0,"travel":travel,"extract":harvest,"aim":aim,"sale":sale,"grams":grams}
	for mode in (3 if can_grate else 2 if can_cut else 1):
		var cut := grams if mode >= 1 else 0
		var grated := grams if mode == 2 else 0
		var cut_time := knife.batches(cut)*knife.seconds
		var grate_time := grater.batches(grated)*grater.seconds
		var swap := 1.0 if grated else 0.0
		var bonus: int = s.bonus + (s.full if grams == s.capacity else 0)
		var price := Market.quote({D.product(kind,Progression.RAW):grams-cut, D.product(kind,knife.output):cut-grated, D.product(kind,grater.output):grated},bonus,s.processed)
		# Walking during processing shortens only the outbound trip.
		var overlap := minf(travel,(cut_time*s.work_move+grate_time*grating.work_move)*s.speed/(s.sprint if profile == 2 else s.speed))
		var rate := price/(duration+cut_time+grate_time+swap-overlap)
		best.rates[["raw","cut","grated"][mode]] = rate*.6
		if rate > best.rate:
			best.merge({"rate":rate,"outbound":travel-overlap,"cut":cut,"grated":grated,"cut_time":cut_time,"grate_time":grate_time,"swap":swap,"price":price},true)
	return best

func choice() -> Upgrade:
	if profile == 6:
		return null
	var best: Upgrade
	var score := -INF
	for u in p.CATALOG:
		if (opening_only and u not in p.TREE.items) or not p.available(u):
			continue
		var rank := -float(p.price(u))
		if u.tool:
			rank *= [.24,.22,.15,.22,.055,.55,0,.72,.22,.22,.22,.22][profile]
		elif u.id.begins_with("bag"):
			rank *= .28 if profile in [0,3] else .55
		elif profile == 2 and u.modifiers.has("power_pct"):
			rank *= .33
		if profile == 7 and (u.id.begins_with("bag") or u.modifiers.has("power_pct")):
			rank *= 2.5
		if profile >= 8 and u.constellation == ["commerce","transport","agility","manual"][profile-8]:
			rank *= .28
		if rank > score:
			best = u
			score = rank
	return best

func track_gap() -> void:
	if not choice():
		gap_start = -1
		return
	for u in p.CATALOG:
		if p.available(u) and p.price(u) <= wallet.cents:
			if gap_start >= 0:
				gaps.append([gap_start,time])
			gap_start = -1
			return
	if gap_start < 0:
		gap_start = time

func simulate() -> Dictionary:
	manual_hits = 0
	samples = []
	current = ""
	wallet.cents = 0
	stock = initial
	time = 0
	trips = 0
	invested = 0
	gap_start = 0
	activities = {}
	unlocks = {"hands":0}
	processed = {"cut":0,"grated":0}
	minutes = []
	purchases = []
	gaps = []
	for i in roundi(horizon/60):
		minutes.append({"minute":i+1,"cents":0})
	world = Territory.new(p)
	milestones = {}
	world.finished.connect(func(id):
		milestones[id] = time
		if id == D.HOLD_BLOCK:
			milestones.hold = time)
	world.awarded.connect(func(id): milestones[id] = time)
	world.unlocked.connect(func(id): milestones["open_"+id] = time)
	advance("orientation",40 if profile == 0 else 5 if profile == 2 else 28)
	while time < horizon and stock > 0:
		var options := world.blocks("farm").filter(func(id): return world.left[id] and world.opened.has(id))
		var delivery := options.is_empty() and not farm_only
		if delivery:
			assert(world.delivery_left() > 0)
			current = D.DELIVERY_BLOCK
		else:
			assert(options.size() > 0)
			options.sort_custom(func(a,b): return world.left[a] < world.left[b])
			current = options.back() if profile in [2,4] else options.front()
		distance_m = stall.distance_to(D.DELIVERY_POS if delivery else D.BLOCKS[current].pos)
		var cycle := plan(null,world.delivery_left() if delivery else world.left[current])
		active_cycle = cycle
		if trips and not advance("return",cycle.travel):
			break
		if not advance("aim",cycle.aim):
			break
		var start := time
		if not advance("extract",cycle.extract):
			stock -= cycle.yields_g[floori((time-start)/cycle.seconds_per_hit)]
			break
		if not milestones.has("hold"):
			manual_hits += cycle.yields_g.size()-1
		stock -= cycle.grams
		var previous := p.stats()
		if delivery:
			world.take_delivery(cycle.grams)
		else:
			world.remove(current,cycle.grams)
		var after := p.stats()
		if previous.bonus != after.bonus or previous.capacity != after.capacity:
			var kind: String = D.BLOCKS[current].kind
			var rate: int = after.bonus+(after.full if cycle.grams == after.capacity else 0)
			cycle.price = Market.quote({D.product(kind,Progression.RAW):cycle.grams-cycle.cut,
				D.product(kind,p.find("knife").tool.output):cycle.cut-cycle.grated,
				D.product(kind,p.find("grater").tool.output):cycle.grated},rate,after.processed)
		start = time
		if not advance("cut",cycle.cut_time):
			var tool := p.stats(null,"knife").tool as HarvestTool
			processed.cut += floori((time-start)/tool.seconds)*tool.batch_g
			break
		processed.cut += cycle.cut
		if not advance("swap",cycle.swap):
			break
		start = time
		if not advance("grate",cycle.grate_time):
			var tool := p.stats(null,"grater").tool as HarvestTool
			processed.grated += floori((time-start)/tool.seconds)*tool.batch_g
			break
		processed.grated += cycle.grated
		if not advance("walk",cycle.outbound) or not advance("sell",cycle.sale):
			break
		trips += 1
		p.record(cycle.price)
		wallet.credit(cycle.price)
		minutes[ceili(time/60)-1].cents += cycle.price
		track_gap()
		var u := choice()
		while u and wallet.cents >= p.price(u):
			if not advance("shop",(11 if profile == 0 else 2 if profile == 2 else 7)+ (8.8 if u.tool else 4.0)/p.stats().speed):
				break
			var cost := p.price(u)
			var before: float = plan().rate
			if not p.buy(u,wallet):
				push_error("Invalid purchase")
				break
			invested += cost
			var gain: float = plan().rate-before
			purchases.append({"id":u.id,"star":u.constellation,"capacity_g":p.stats().capacity,"level":p.level(u.id),"at_s":time,"cost":cost,"euros_min_after":plan().rates,"payback_s":cost/gain if gain>0 else null})
			if u.tool:
				unlocks[u.id] = time
			track_gap()
			u = choice()
	if stock == 0:
		advance("depleted",horizon-time)
	if gap_start >= 0 and choice():
		gaps.append([gap_start,time])
	var gross := 0
	var spent := 0
	var index := 0
	for minute in minutes:
		gross += minute.cents
		while index < purchases.size() and purchases[index].at_s <= minute.minute*60:
			spent += purchases[index].cost
			index += 1
		minute.gross = gross
		minute.invested = spent
		minute.balance = gross-spent
	assert(gross == p.earned and gross-spent == wallet.cents)
	assert(stock >= 0 and initial-stock >= processed.cut and processed.cut >= processed.grated)
	var longest := 0.0
	var last := 0.0
	for purchase in purchases:
		longest = maxf(longest,purchase.at_s-last)
		last = purchase.at_s
	var final_cycle := plan()
	var seconds: float = final_cycle.price/final_cycle.rate
	var manual_rate: float = final_cycle.grams/seconds
	if horizon == TARGET_SECONDS:
		var history := []
		var acquired := 0
		var tools := 0
		for i in range(29,minutes.size(),30):
			var minute: Dictionary = minutes[i]
			while acquired < purchases.size() and purchases[acquired].at_s <= minute.minute*60:
				if p.find(purchases[acquired].id).tool:
					tools += 1
				acquired += 1
			minute.skills = acquired-tools
			history.append(minute)
		var events := {}
		for event in purchases:
			events[event.id] = event.at_s
		print(PROFILES[profile]," skills ",history.map(func(m): return m.skills)," last min ",last/60," remaining kg ",stock*.001," longest min ",longest/60)
		return {"delivery_supply_g":initial-on_field,"milestones_s":milestones,"half_hours":history,"acquired_s":events,"seconds":activities,"stock_g":stock,
			"longest_purchase_gap_s":longest,"last_purchase_s":last,"trips":trips,"gross":gross,"spent":spent}
	var required_rate := float(stock)/(TARGET_SECONDS-horizon)
	print(PROFILES[profile]," ",milestones," trips ",trips," ",unlocks," gross ",p.earned*.01," gap ",longest," purchases ",purchases.size()," last ",last)
	return {"milestones_s":milestones,"longest_purchase_gap_s":longest,"manual_g_s":manual_rate,
		"required_g_s_after_30min_for_5h":required_rate,"manual_finish_s":horizon+stock/manual_rate,
		"minutes":minutes,"gross":p.earned,"balance":wallet.cents,"spent":invested,"initial_g":initial,"on_field_g":on_field,
		"extracted_g":initial-stock,"processed_g":processed,"purchases":purchases,"tools_s":unlocks,
		"seconds":activities,"unaffordable_s":gaps,"trips":trips,"capacity_g":p.stats().capacity,"distance_m":distance_m}
