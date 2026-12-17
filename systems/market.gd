class_name Market
extends Node

const Sale = preload("res://systems/sale.gd")
signal completed(transaction: Sale)
signal sold(proceeds: int)

var bonus_percent := 0

var processed_bonus := 0
var full_bonus := 0

static func quote(batch: Dictionary, bonus: int, processed := 0) -> int:
	var total := 0
	for product: CheeseProduct in batch:
		var premium := processed if product.processing != &"bruto" else 0
		total += batch[product] * product.cents_per_kg * (100 + bonus + premium)
	@warning_ignore("integer_division")
	return (total + 50000) / 100000

func value(bag: Inventory) -> int:
	return quote(bag.contents(),bonus_percent + (full_bonus if bag.free_space() == 0 else 0), processed_bonus)

func sell(bag: Inventory, wallet: Wallet, origin := Sale.Origin.MANUAL) -> int:
	if bag.grams == 0:
		return 0
	var proceeds := value(bag)
	var batch := bag.take_all()
	var stall := get_parent() as Node3D
	var point := stall.global_position if stall and stall.is_inside_tree() else Vector3.ZERO
	var transaction := Sale.new(batch, proceeds, wallet.cents + proceeds, origin, point, wallet.best_sale)
	if transaction.record:
		wallet.best_sale = proceeds
	wallet.credit(proceeds)
	sold.emit(proceeds)
	completed.emit(transaction)
	return proceeds
