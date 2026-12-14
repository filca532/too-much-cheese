class_name Inventory
extends Node

signal changed(grams: int, capacity: int)

@export_range(1, 10000000) var capacity: int = 5000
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
