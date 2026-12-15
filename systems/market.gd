class_name Market
extends Node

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

func sell(bag: Inventory, wallet: Wallet) -> int:
	if bag.grams == 0:
		return 0
	var proceeds := value(bag)
	bag.take_all()
	wallet.credit(proceeds)
	sold.emit(proceeds)
	return proceeds
