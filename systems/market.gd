class_name Market
extends Node

signal sold(proceeds: int)

func sell(bag: Inventory, wallet: Wallet) -> int:
	if bag.grams == 0:
		return 0
	var batch := bag.take_all()
	var total: int = 0
	for product: CheeseProduct in batch:
		total += batch[product] * product.cents_per_kg
	# Round once per sale, half a cent upwards.
	@warning_ignore("integer_division")
	var proceeds := (total + 500) / 1000
	wallet.credit(proceeds)
	sold.emit(proceeds)
	return proceeds
