extends RefCounted

signal unlocked(id: String)
signal finished(id: String)
signal awarded(id: String)
signal passive_acquired(id: String)
const D = preload("res://data/world.gd")
var p: Progression
var legacy := false
var left := {}
var opened := {}
var gifts := {}
var rewards := {}
var fields := {}
var extracted := 0
var delivered_g := 0

func delivery_left() -> int:
	if not rewards.has("blueprint") or delivered_g >= D.DELIVERY_COUNT*D.DELIVERY_MASS:
		return 0
	return D.DELIVERY_MASS-delivered_g%D.DELIVERY_MASS

func take_delivery(grams: int) -> bool:
	if grams <= 0 or grams > delivery_left():
		return false
	delivered_g += grams
	extracted += grams
	if delivered_g%D.DELIVERY_MASS == 0:
		fields.erase("delivery")
	return true

var seconds := 0.0
var active := "farm"

func _init(progress: Progression) -> void:
	p = progress
	for id in D.BLOCKS:
		left[id] = D.mass(id,legacy)
	check()
	p.purchased.connect(check)

func state(id: String) -> String:
	if not opened.has(id):
		return "Bloqueado"
	if left[id] == 0:
		return "Completado"
	return "Disponible" if left[id] == D.mass(id,legacy) else "En curso"

func blocks(zone: String) -> Array:
	return left.keys().filter(func(id): return D.BLOCKS[id].zone == zone)

func count(zone: String) -> int:
	return blocks(zone).filter(func(id): return left[id] == 0).size()

func progress(zone: String) -> float:
	var ids := blocks(zone)
	var total := 0.0
	for id in ids:
		total += 1.0-float(left[id])/D.mass(id,legacy)
	return total/maxi(1,ids.size())

func reason(rule: Dictionary, zone: String) -> String:
	if rule.has("done") and left[rule.done]:
		return "Completa "+D.BLOCKS[rule.done].name
	if rule.has("count") and count(zone) < rule.count:
		return "Completa %d bloques" % rule.count
	if rule.has("progress") and progress(zone) < rule.progress:
		return "Alcanza el %d %% de la zona" % (rule.progress*100)
	if rule.has("grams") and extracted < rule.grams:
		return "Extrae %d g" % rule.grams
	if rule.has("skill") and not p.level(rule.skill):
		return "Compra "+p.find(rule.skill).title
	if rule.has("reward") and not rewards.has(rule.reward):
		return "Falta la recompensa de zona"
	return ""

func unlock(id: String) -> void:
	if not opened.has(id):
		opened[id] = true
		unlocked.emit(id)

func award(id: String) -> void:
	if not rewards.has(id):
		rewards[id] = true
		awarded.emit(id)

func pay(id: String, wallet: Wallet) -> bool:
	var zone: String = id if D.ZONES.has(id) else D.BLOCKS[id].zone
	var rule: Dictionary = D.ZONES[id].requires if id == zone else D.BLOCKS[id].requires
	if opened.has(id) or (id != zone and not opened.has(zone)) or reason(rule,zone):
		return false
	var cost: int = rule.get("cents",0)
	if cost <= 0 or wallet.cents < cost:
		return false
	unlock(id)
	wallet.spend(cost)
	check()
	return true

func check() -> void:
	for zone in D.ZONES:
		var z: Dictionary = D.ZONES[zone]
		if z.scene and not z.requires.has("cents") and not reason(z.requires,zone):
			unlock(zone)
		if not opened.has(zone):
			continue
		for id in blocks(zone):
			if not opened.has(id) and not D.BLOCKS[id].requires.has("cents") and not reason(D.BLOCKS[id].requires,zone):
				unlock(id)
		if z.reward and progress(zone) == 1.0:
			award(z.reward)
	if not reason(D.WORKSHOP,"farm"):
		award("workshop")
	if gifts:
		apply_gifts()

func grant(id: String) -> void:
	if gifts.has(id):
		return
	gifts[id] = D.BLOCKS.keys().filter(func(key): return D.BLOCKS[key].passive == id).front()
	apply_gifts()
	passive_acquired.emit(id)

func apply_gifts() -> void:
	var mods := {}
	for id in gifts:
		var gift: Dictionary = D.GIFTS[id]
		if not reason(gift.when,D.BLOCKS[gifts[id]].zone):
			for key in gift.mods:
				mods[key] = mods.get(key,0)+gift.mods[key]
	if mods != p.passive:
		p.passive = mods
		p.updated.emit()

func remove(id: String, grams: int) -> bool:
	if not opened.has(id) or grams <= 0 or grams > left[id]:
		return false
	left[id] -= grams
	extracted += grams
	if not left[id]:
		fields.erase(id)
		grant(D.BLOCKS[id].passive)
	check()
	if not left[id]:
		finished.emit(id)
	return true
