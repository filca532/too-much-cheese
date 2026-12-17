extends RefCounted

enum Origin { MANUAL, MOUSE, VILLAGE }
var id := get_instance_id()
var grams := 0
var cents: int
var balance: int
var origin: Origin
var position: Vector3
var previous_best: int
var record := false
var items: Array[Dictionary] = []

func _init(batch: Dictionary, amount: int, total: int, source: Origin, point: Vector3, best: int) -> void:
	cents = amount
	balance = total
	origin = source
	position = point
	previous_best = best
	record = source == Origin.MANUAL and amount > best
	for product: CheeseProduct in batch:
		grams += batch[product]
		items.append({"kind":product.variety,"stage":product.processing,"grams":batch[product]})
