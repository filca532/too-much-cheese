class_name Wallet
extends Node

signal changed(balance: int)
var cents: int = 0

func credit(amount: int) -> void:
	if amount > 0:
		cents += amount
		changed.emit(cents)
