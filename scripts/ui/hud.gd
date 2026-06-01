extends Control
class_name HUD

@onready var health_bar: ProgressBar = $MarginContainer/Panel/VBoxContainer/HealthRow/HealthBar
@onready var health_text: Label = $MarginContainer/Panel/VBoxContainer/HealthRow/HealthText
@onready var score_text: Label = $MarginContainer/Panel/VBoxContainer/ScoreText
@onready var enemies_text: Label = $MarginContainer/Panel/VBoxContainer/EnemiesText
@onready var room_text: Label = $MarginContainer/Panel/VBoxContainer/RoomText
@onready var difficulty_text: Label = $MarginContainer/Panel/VBoxContainer/DifficultyText
@onready var objective_text: Label = $MarginContainer/Panel/VBoxContainer/ObjectiveText
@onready var attack_cooldown_bar: ProgressBar = $MarginContainer/Panel/VBoxContainer/AttackRow/AttackCooldownBar

var tracked_player: Node


func _process(_delta: float) -> void:
	if tracked_player and is_instance_valid(tracked_player) and tracked_player.has_method("get_attack_cooldown_ratio"):
		set_attack_cooldown_ratio(float(tracked_player.call("get_attack_cooldown_ratio")))


func track_player(player_ref: Node) -> void:
	tracked_player = player_ref


func set_health(current_health: int, max_health: int) -> void:
	health_bar.max_value = max_health
	health_bar.value = current_health
	health_text.text = "%d / %d" % [current_health, max_health]


func set_score(score: int) -> void:
	score_text.text = "Score: %d" % score


func set_enemies_remaining(count: int) -> void:
	enemies_text.text = "Enemies Remaining: %d" % count


func set_room(room_name: String) -> void:
	room_text.text = "Room: %s" % room_name


func set_difficulty(difficulty_label: String) -> void:
	difficulty_text.text = "Difficulty: %s" % difficulty_label


func set_objective(objective: String) -> void:
	objective_text.text = "Objective: %s" % objective


func set_attack_cooldown_ratio(ratio: float) -> void:
	attack_cooldown_bar.max_value = 1.0
	attack_cooldown_bar.value = clamp(ratio, 0.0, 1.0)
