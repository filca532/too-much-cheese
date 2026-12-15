extends SceneTree
const D = preload("res://data/world.gd")

func _initialize() -> void:
	change_scene_to_file("res://farm/farm.tscn")
	run.call_deferred()

func run() -> void:
	await scene_changed
	var farm = current_scene
	var player: Farmer = farm.get_node("Player")
	var p := player.progress
	for u in p.TREE.items:
		p.levels[u.id] = 1
	p.equip("knife")
	var market: Market = farm.get_node("Stall/Market")
	var sold := 0
	var durations := PackedInt64Array()
	for id in farm.world.blocks("farm"):
		var block: CheeseBlock = farm.blocks[id]
		while block.updating():
			OS.delay_msec(1)
			await process_frame
		assert(not block.locked)
		var volume := block.volume
		var initial := volume.total
		assert(initial == D.BLOCKS[id].grams)
		var cells := volume.fragments()
		var hits := 0
		while volume.remaining:
			if not player.bag.free_space():
				sold += player.bag.grams
				assert(market.sell(player.bag,player.wallet) > 0)
			while not volume.solid(cells.back()):
				cells.pop_back()
			var point := block.to_global((Vector3(cells.back())+Vector3.ONE*.5)*volume.step)
			var before := volume.remaining
			var start := Time.get_ticks_usec()
			var n := block.gather(point,player.probe.tool,player.bag) if block.pieces else block.use(point,player.probe.tool,player.bag,null)
			durations.append(Time.get_ticks_usec()-start)
			hits += 1
			assert(n > 0 and n == before-volume.remaining and farm.world.left[id] == volume.remaining)
			assert(sold+player.bag.grams == farm.world.extracted)
			if hits%50 == 0:
				await process_frame
		assert(volume.fragments().is_empty())
		print(id," ",initial," g / ",hits," hits")
		await process_frame
	durations.sort()
	assert(farm.world.progress("farm") == 1 and farm.world.gifts.size() == 5)
	print("PASS ",farm.world.extracted," g, ",durations.size()," hits, median / p95 us ",durations[durations.size()/2]," / ",durations[floori(.95*durations.size())])
	OS.delay_msec(800)
	quit()
