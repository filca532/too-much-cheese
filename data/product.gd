class_name CheeseProduct
extends Resource

@export var variety: StringName = &"alpino"
@export var processing: StringName = &"bruto"
@export_range(0, 1000000) var cents_per_kg: int = 100
