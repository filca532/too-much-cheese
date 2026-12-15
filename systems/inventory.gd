class_name Inventory
extends Node

signal changed(grams: int, capacity: int)

@export_range(1, 10000000) var capacity: int = 100
var grams: int = 0
var _items: Dictionary[CheeseProduct, int] = {}

func free_space() -> int:
	return maxi(0, capacity - grams)

func deposit(product: CheeseProduct, amount: int) -> int:
	var accepted := clampi(amount, 0, free_space())
	if accepted > 0:
		_items[product] = _items.get(product, 0) + accepted
		grams += accepted
		changed.emit(grams, capacity)
	return accepted

func take_all() -> Dictionary[CheeseProduct, int]:
	var batch := _items
	_items = {}
	grams = 0
	changed.emit(grams, capacity)
	return batch

func contents() -> Dictionary:
	return _items.duplicate()

func amount(product: CheeseProduct) -> int:
	var sum := 0
	for item in _items:
		if item.processing == product.processing and (product.variety == &"alpino" or item.variety == product.variety):
			sum += _items[item]
	return sum

func process_batch(tool: HarvestTool) -> int:
	var n := mini(amount(tool.source), tool.batch_g)
	if n <= 0 or not tool.output or tool.source == tool.output:
		return 0
	var left := n
	for item in _items.keys():
		if item.processing != tool.source.processing:
			continue
		var part := mini(left,_items[item])
		var output := preload("res://data/world.gd").product(item.variety,tool.output)
		_items[item] -= part
		if not _items[item]:
			_items.erase(item)
		_items[output] = _items.get(output,0)+part
		left -= part
		if not left:
			break
	changed.emit(grams, capacity)
	return n
