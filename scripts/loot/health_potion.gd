extends "res://scripts/loot/loot_base.gd"
class_name HealthPotion

@export var heal_amount: int = 25


func get_heal_amount() -> int:
	return heal_amount
