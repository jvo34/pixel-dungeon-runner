extends "res://scripts/enemies/enemy_base.gd"
class_name Slime


func _ready() -> void:
	max_health = 40
	move_speed = 90.0
	chase_range = 240.0
	attack_range = 26.0
	attack_cooldown = 1.0
	contact_damage = 12
	score_value = 35
	loot_drop_chance = 0.45
	super._ready()
