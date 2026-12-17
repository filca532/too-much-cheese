extends RefCounted

const D = preload("res://data/world.gd")
const Territory = preload("res://systems/territory.gd")
const VERSION := 2
const STAGES := [Progression.RAW,preload("res://data/cut.tres"),preload("res://data/grated.tres")]
var path := "user://valle.sav"
var protected := false
var message := ""
var save_ms := 0.0
var load_ms := 0.0
var size := 0
var backup_only := false

func snapshot(player: Farmer, world: Territory) -> Dictionary:
	var p := player.progress
	var items := []
	var contents := player.bag.contents()
	for product in contents:
		items.append([str(product.variety),str(product.processing),contents[product]])
	var fields := {}
	for id in world.fields:
		var v: CheeseVolume = world.fields[id]
		if v.remaining and v.remaining < v.total:
			fields[id] = v.pack()
	return {"version":VERSION,"legacy":world.legacy,"position":player.position,"yaw":player.rotation.y,"pitch":player.camera.rotation.x,
		"best_sale":player.wallet.best_sale,"cash":player.wallet.cents,"earned":p.earned,"hands":0,"items":items,
		"levels":p.levels,"slot":p.equipped,"gifts":world.gifts,"opened":world.opened,
		"rewards":world.rewards,"left":world.left,"fields":fields,"extracted":world.extracted,
		"seconds":world.seconds,"zone":world.active,"delivered_g":world.delivered_g}

func digest(data: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(data)
	return hash.finish()

func read(file_name: String) -> Dictionary:
	if not FileAccess.file_exists(file_name):
		return {}
	var f := FileAccess.open(file_name,FileAccess.READ)
	if not f or f.get_length() <= 32 or f.get_length() > 67108864:
		return {}
	var checksum := f.get_buffer(32)
	var body := f.get_buffer(f.get_length()-32)
	if digest(body) != checksum:
		return {}
	var raw = bytes_to_var(body)
	if raw is Dictionary and raw.get("version") == 1:
		raw.legacy = true
		raw.version = VERSION
	if raw is Dictionary and raw.get("version") == VERSION:
		return raw
	return {}

func write(player: Farmer, world: Territory, explicit := false) -> bool:
	if OS.is_debug_build() and player.bag.grams > player.bag.capacity-player.progress.temporary.get("capacity_g",0):
		message = "Vacía el exceso de la mochila de prueba antes de guardar"
		return false
	if protected and not explicit:
		return false
	var start := Time.get_ticks_usec()
	var body := var_to_bytes(snapshot(player,world))
	var tmp := path+".tmp"
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if not f:
		return false
	f.store_buffer(digest(body))
	f.store_buffer(body)
	f.flush()
	f.close()
	if read(tmp).is_empty():
		return false
	var dir := DirAccess.open("user://")
	if FileAccess.file_exists(path) and not backup_only and not read(path).is_empty():
		if dir.rename(path,path+".bak") != OK:
			return false
	if dir.rename(tmp,path) != OK:
		return false
	backup_only = false
	protected = false
	save_ms = (Time.get_ticks_usec()-start)*.001
	size = body.size()+32
	return true

func load_game(player: Farmer, world: Territory) -> bool:
	var start := Time.get_ticks_usec()
	for suffix in ["",".bak",".tmp"]:
		if not FileAccess.file_exists(path+suffix):
			continue
		var data := read(path+suffix)
		if not validate(data,player,world):
			protected = true
			backup_only = true
			message = "Error de carga · Autoguardado pausado"
			continue
		var p := player.progress
		p.levels = data.levels
		p.equipped = data.slot
		p.earned = data.earned
		player.wallet.cents = data.cash
		player.wallet.best_sale = data.best_sale
		player.position = data.position
		player.rotation.y = data.yaw
		player.camera.rotation.x = data.pitch
		world.active = data.zone
		world.legacy = data.legacy
		world.left.merge(data.left,true)
		world.fields = data.volumes
		world.extracted = data.extracted
		world.delivered_g = data.delivered_g
		world.seconds = data.seconds
		world.opened = data.opened
		world.rewards = data.rewards
		world.gifts = data.gifts
		world.check()
		p.updated.emit()
		for item in data.items:
			player.bag.deposit(resolve(item),item[2])
		size = FileAccess.get_file_as_bytes(path+suffix).size()
		load_ms = (Time.get_ticks_usec()-start)*.001
		if suffix:
			backup_only = true
			protected = true
			message = "Copia recuperada · Guarda con J para reanudar"
		return true
	return false

func resolve(item: Array) -> CheeseProduct:
	for stage in STAGES:
		if item[1] == str(stage.processing) and (item[0] == str(stage.variety) or D.KINDS.has(item[0])):
			return D.product(item[0],stage)
	return null

# Validate in isolation before touching the live scene.
func validate(d: Dictionary, player: Farmer, world: Territory) -> bool:
	if not d.has("best_sale"):
		d.best_sale = 0
	if not d.has("delivered_g"):
		d.delivered_g = 0
	var snapshot_template := snapshot(player,world)
	for key in snapshot_template:
		if not d.has(key) or typeof(d[key]) != typeof(snapshot_template[key]):
			return false
	if not d.position.is_finite() or not is_finite(d.yaw) or not is_finite(d.pitch) or not is_finite(d.seconds):
		return false
	if not D.ZONES.has(d.zone) or not D.ZONES[d.zone].scene or not d.opened.has(d.zone) or min(d.best_sale,d.cash,d.earned,d.hands,d.seconds) < 0:
		return false
	var p := Progression.new(player.progress.base_capacity,player.progress.walk,player.progress.sprint)
	for id in d.opened:
		if not D.ZONES.has(id) and not D.BLOCKS.has(id):
			return false
	for id in d.levels:
		if not id is String or not p.find(id) or d.levels[id] not in [0,1]:
			return false
	p.levels = d.levels
	if d.slot != "hands" and (not p.level(d.slot) or not p.find(d.slot).tool):
		return false
	var extracted := 0
	d.volumes = {}
	for id in d.left:
		if not D.BLOCKS.has(id) or not d.left[id] is int:
			return false
		var b: Dictionary = D.BLOCKS[id]
		var total := D.mass(id,d.legacy)
		var n: int = d.left[id]
		if n < 0 or n > total or (n < total and not d.opened.has(id)):
			return false
		extracted += total-n
		if n == 0 and not d.gifts.has(b.passive):
			return false
		if n > 0 and n < total:
			if not d.fields.get(id) is PackedByteArray:
				return false
			var v := CheeseVolume.new(b.size,D.STEP,1 if d.legacy else D.KINDS[b.kind].density,D.profile(b))
			if v.total != total or not v.restore(d.fields[id],n):
				return false
			d.volumes[id] = v
	if d.delivered_g < 0 or d.delivered_g > D.DELIVERY_COUNT*D.DELIVERY_MASS:
		return false
	if d.delivered_g:
		if not d.rewards.has("blueprint") or world.blocks("farm").any(func(id): return d.left.get(id,-1) != 0):
			return false
		extracted += d.delivered_g
		var used: int = d.delivered_g%D.DELIVERY_MASS
		if used:
			if not d.fields.get("delivery") is PackedByteArray:
				return false
			var b: Dictionary = D.BLOCKS[D.DELIVERY_BLOCK]
			var v := CheeseVolume.new(b.size,D.STEP,D.KINDS[b.kind].density,D.profile(b))
			if not v.restore(d.fields.delivery,D.DELIVERY_MASS-used):
				return false
			d.volumes.delivery = v
	if extracted != d.extracted or d.fields.size() != d.volumes.size():
		return false
	for id in d.gifts:
		if not D.GIFTS.has(id) or not D.BLOCKS.has(d.gifts[id]) or D.BLOCKS[d.gifts[id]].passive != id:
			return false
	var test := Territory.new(p)
	test.legacy = d.legacy
	test.gifts = d.gifts
	test.left.merge(d.left,true)
	test.extracted = extracted
	test.rewards = d.rewards
	test.apply_gifts()
	var grams := 0
	for item in d.items:
		if not item is Array or item.size() != 3 or not item[0] is String or not item[1] is String or not item[2] is int or item[2] <= 0 or not resolve(item):
			return false
		grams += item[2]
	return grams <= p.stats().capacity
