extends "res://scripts/loot/loot_base.gd"
class_name Coin

@export var value: int = 25


func get_value() -> int:
	return value
