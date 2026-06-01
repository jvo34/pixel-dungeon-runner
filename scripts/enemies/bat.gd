extends "res://scripts/enemies/enemy_base.gd"
class_name Bat


func _ready() -> void:
	max_health = 20
	move_speed = 165.0
	chase_range = 360.0
	attack_range = 22.0
	attack_cooldown = 0.65
	contact_damage = 8
	score_value = 50
	loot_drop_chance = 0.3
	super._ready()
