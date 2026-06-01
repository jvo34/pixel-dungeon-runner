extends CharacterBody2D
class_name EnemyBase

signal died(enemy)

enum State {
	IDLE,
	WANDER,
	CHASE,
	ATTACK,
	DEAD
}

@export var max_health: int = 30
@export var move_speed: float = 110.0
@export var acceleration: float = 900.0
@export var contact_damage: int = 10
@export var chase_range: float = 280.0
@export var attack_range: float = 28.0
@export var attack_cooldown: float = 0.9
@export var wander_radius: float = 96.0
@export var wander_interval_min: float = 0.8
@export var wander_interval_max: float = 1.8
@export var score_value: int = 35
@export var loot_drop_chance: float = 0.35
@export var guaranteed_drop: String = ""
@export var separation_speed_multiplier: float = 0.72
@export var attack_recoil_force: float = 140.0

@onready var body_visual: Polygon2D = $Body
@onready var collider: CollisionShape2D = $CollisionShape2D

var current_health: int = 0
var state: State = State.IDLE
var player: Node2D
var spawn_position: Vector2
var wander_target: Vector2
var wander_timer: float = 0.0
var attack_timer: float = 0.0
var hit_flash_timer: float = 0.0


func _ready() -> void:
	add_to_group("enemies")
	current_health = max_health
	spawn_position = global_position
	wander_target = global_position
	wander_timer = randf_range(wander_interval_min, wander_interval_max)


func setup_player(target_player: Node2D) -> void:
	player = target_player


func apply_difficulty(config: Dictionary) -> void:
	var health_multiplier := float(config.get("enemy_health_multiplier", 1.0))
	var damage_multiplier := float(config.get("enemy_damage_multiplier", 1.0))
	var speed_multiplier := float(config.get("enemy_speed_multiplier", 1.0))
	var cooldown_multiplier := float(config.get("enemy_attack_cooldown_multiplier", 1.0))

	max_health = max(int(round(float(max_health) * health_multiplier)), 1)
	contact_damage = max(int(round(float(contact_damage) * damage_multiplier)), 1)
	move_speed = max(move_speed * speed_multiplier, 20.0)
	attack_cooldown = max(attack_cooldown * cooldown_multiplier, 0.2)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return

	_update_timers(delta)
	_refresh_player_reference()
	_update_state()

	match state:
		State.IDLE:
			_process_idle(delta)
		State.WANDER:
			_process_wander(delta)
		State.CHASE:
			_process_chase(delta)
		State.ATTACK:
			_process_attack(delta)

	move_and_slide()


func _update_timers(delta: float) -> void:
	if wander_timer > 0.0:
		wander_timer -= delta
	if attack_timer > 0.0:
		attack_timer -= delta
	if hit_flash_timer > 0.0:
		hit_flash_timer -= delta
		if hit_flash_timer <= 0.0 and body_visual:
			body_visual.modulate = Color(1.0, 1.0, 1.0)


func _refresh_player_reference() -> void:
	if player and is_instance_valid(player):
		return
	player = get_tree().get_first_node_in_group("player") as Node2D


func _update_state() -> void:
	if player == null:
		if state == State.IDLE and wander_timer <= 0.0:
			state = State.WANDER
		return

	var distance_to_player := global_position.distance_to(player.global_position)
	if distance_to_player <= attack_range:
		state = State.ATTACK
	elif distance_to_player <= chase_range:
		state = State.CHASE
	elif state == State.CHASE or state == State.ATTACK:
		state = State.WANDER
	elif state == State.IDLE and wander_timer <= 0.0:
		state = State.WANDER


func _process_idle(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)
	if wander_timer <= 0.0:
		_pick_new_wander_target()
		state = State.WANDER


func _process_wander(delta: float) -> void:
	if global_position.distance_to(wander_target) < 10.0 or wander_timer <= 0.0:
		if randf() < 0.2:
			state = State.IDLE
			wander_timer = randf_range(wander_interval_min, wander_interval_max)
			return
		_pick_new_wander_target()

	var dir := (wander_target - global_position).normalized()
	var target_velocity := dir * (move_speed * 0.6)
	velocity = velocity.move_toward(target_velocity, acceleration * delta)


func _process_chase(delta: float) -> void:
	if player == null:
		state = State.WANDER
		return
	var to_player := player.global_position - global_position
	var distance_to_player := to_player.length()
	if distance_to_player < attack_range * 0.9:
		var away_dir := (global_position - player.global_position).normalized()
		if away_dir == Vector2.ZERO:
			away_dir = Vector2.RIGHT
		var separate_velocity := away_dir * (move_speed * separation_speed_multiplier)
		velocity = velocity.move_toward(separate_velocity, acceleration * delta)
		return

	var dir := to_player.normalized()
	var target_velocity := dir * move_speed
	velocity = velocity.move_toward(target_velocity, acceleration * delta)


func _process_attack(delta: float) -> void:
	if player == null:
		state = State.WANDER
		return

	var to_player := player.global_position - global_position
	var distance_to_player := to_player.length()
	if distance_to_player < attack_range * 0.85:
		var away_dir := (global_position - player.global_position).normalized()
		if away_dir == Vector2.ZERO:
			away_dir = Vector2.RIGHT
		var retreat_velocity := away_dir * (move_speed * separation_speed_multiplier)
		velocity = velocity.move_toward(retreat_velocity, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)

	if attack_timer <= 0.0 and distance_to_player <= attack_range * 1.1:
		_attack_player()
		attack_timer = attack_cooldown

	if distance_to_player > attack_range * 1.35:
		state = State.CHASE


func _pick_new_wander_target() -> void:
	wander_timer = randf_range(wander_interval_min, wander_interval_max)
	var offset := Vector2(randf_range(-wander_radius, wander_radius), randf_range(-wander_radius, wander_radius))
	wander_target = spawn_position + offset


func _attack_player() -> void:
	if player and is_instance_valid(player) and player.has_method("take_damage"):
		var hit_applied := bool(player.call("take_damage", contact_damage, global_position))
		if hit_applied:
			var recoil_dir := (global_position - player.global_position).normalized()
			if recoil_dir == Vector2.ZERO:
				recoil_dir = Vector2.RIGHT
			velocity += recoil_dir * attack_recoil_force


func take_damage(amount: int, source_position: Vector2 = global_position) -> void:
	if state == State.DEAD:
		return

	current_health = max(current_health - amount, 0)
	_trigger_hit_flash()

	var knockback_dir := (global_position - source_position).normalized()
	if knockback_dir == Vector2.ZERO:
		knockback_dir = Vector2.RIGHT
	velocity += knockback_dir * 160.0

	if current_health <= 0:
		_die()


func _trigger_hit_flash() -> void:
	hit_flash_timer = 0.1
	if body_visual:
		body_visual.modulate = Color(1.0, 0.5, 0.5)


func _die() -> void:
	state = State.DEAD
	remove_from_group("enemies")
	velocity = Vector2.ZERO
	if collider:
		collider.disabled = true

	died.emit(self)

	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.2, 0.2), 0.14)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.14)
	tween.finished.connect(queue_free)


func get_score_value() -> int:
	return score_value


func should_drop_loot() -> bool:
	if guaranteed_drop != "":
		return true
	return randf() <= loot_drop_chance


func get_drop_type() -> String:
	if guaranteed_drop != "":
		return guaranteed_drop
	if randf() < 0.8:
		return "coin"
	return "potion"
