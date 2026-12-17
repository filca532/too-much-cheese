class_name Wallet
extends Node

signal changed(balance: int)
var best_sale := 0
var cents: int = 0

func credit(amount: int) -> void:
	if amount > 0:
		cents += amount
		changed.emit(cents)

func spend(cost: int) -> bool:
	if cost < 0 or cents < cost:
		return false
	cents -= cost
	changed.emit(cents)
	return true
