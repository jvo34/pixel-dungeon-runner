extends CharacterBody2D
class_name Player

signal health_changed(current_health: int, max_health: int)
signal died
signal attack_performed
signal damaged(amount: int, current_health: int)

@export var max_health: int = 100
@export var move_speed: float = 240.0
@export var acceleration: float = 1500.0
@export var deceleration: float = 1300.0
@export var attack_damage: int = 20
@export var attack_range: float = 44.0
@export var attack_cooldown: float = 0.35
@export var invincibility_time: float = 0.85
@export var hit_knockback_force: float = 260.0
@export var dash_enabled: bool = true
@export var dash_speed: float = 520.0
@export var dash_duration: float = 0.12
@export var dash_cooldown: float = 1.1

var damage_taken_multiplier: float = 1.0

@onready var body_visual: Polygon2D = $Body
@onready var slash_visual: Polygon2D = $Slash
@onready var camera: Camera2D = $Camera2D
@onready var collider: CollisionShape2D = $CollisionShape2D

var current_health: int = 0

var _input_vector: Vector2 = Vector2.ZERO
var _facing: Vector2 = Vector2.RIGHT
var _attack_cooldown_left: float = 0.0
var _invincibility_left: float = 0.0
var _dash_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _dash_direction: Vector2 = Vector2.ZERO
var _shake_intensity: float = 0.0
var _is_dead: bool = false


func _ready() -> void:
	add_to_group("player")
	current_health = max_health
	slash_visual.visible = false
	health_changed.emit(current_health, max_health)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return

	_update_timers(delta)
	_handle_input()

	if _dash_left > 0.0:
		velocity = _dash_direction * dash_speed
	else:
		var target_velocity := _input_vector * move_speed
		var accel := acceleration if _input_vector != Vector2.ZERO else deceleration
		velocity = velocity.move_toward(target_velocity, accel * delta)

	move_and_slide()


func _process(delta: float) -> void:
	_update_camera_shake(delta)


func _handle_input() -> void:
	_input_vector = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _input_vector != Vector2.ZERO:
		_facing = _input_vector.normalized()

	if Input.is_action_just_pressed("attack_mouse"):
		var mouse_dir := (get_global_mouse_position() - global_position).normalized()
		if mouse_dir != Vector2.ZERO:
			_facing = mouse_dir
		_try_attack()
	elif Input.is_action_just_pressed("attack"):
		_try_attack()

	if dash_enabled and Input.is_action_just_pressed("dash"):
		_try_dash()


func _update_timers(delta: float) -> void:
	if _attack_cooldown_left > 0.0:
		_attack_cooldown_left -= delta
	if _invincibility_left > 0.0:
		_invincibility_left -= delta
	if _dash_left > 0.0:
		_dash_left -= delta
	if _dash_cooldown_left > 0.0:
		_dash_cooldown_left -= delta

	if _invincibility_left > 0.0:
		var blink_on := int(_invincibility_left * 24.0) % 2 == 0
		body_visual.visible = blink_on
	else:
		body_visual.visible = true


func _try_attack() -> void:
	if _attack_cooldown_left > 0.0:
		return

	_attack_cooldown_left = attack_cooldown
	attack_performed.emit()
	_show_slash_feedback()

	var circle := CircleShape2D.new()
	circle.radius = attack_range

	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle
	query.transform = Transform2D(0.0, global_position + (_facing * attack_range * 0.55))
	query.collision_mask = 4
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [self]

	var hits: Array = get_world_2d().direct_space_state.intersect_shape(query, 16)
	var damaged_targets: Dictionary = {}
	for hit in hits:
		var collider_hit: Variant = hit.get("collider")
		if collider_hit == null:
			continue
		if not (collider_hit is Node):
			continue
		var collider_node: Node = collider_hit as Node
		if not collider_node.is_in_group("enemies"):
			continue
		if damaged_targets.has(collider_node):
			continue
		damaged_targets[collider_node] = true
		if collider_node.has_method("take_damage"):
			collider_node.call("take_damage", attack_damage, global_position)


func _show_slash_feedback() -> void:
	slash_visual.visible = true
	slash_visual.rotation = _facing.angle()
	slash_visual.position = _facing * 18.0
	slash_visual.modulate = Color(1.0, 0.95, 0.6, 0.95)

	var tween := create_tween()
	tween.tween_property(slash_visual, "modulate:a", 0.0, 0.12)
	tween.finished.connect(
		func() -> void:
			if is_instance_valid(slash_visual):
				slash_visual.visible = false
				slash_visual.position = Vector2.ZERO
	)


func _try_dash() -> void:
	if not dash_enabled:
		return
	if _dash_cooldown_left > 0.0 or _dash_left > 0.0:
		return

	var desired_dir := _input_vector if _input_vector != Vector2.ZERO else _facing
	if desired_dir == Vector2.ZERO:
		return

	_dash_direction = desired_dir.normalized()
	_dash_left = dash_duration
	_dash_cooldown_left = dash_cooldown


func apply_difficulty(config: Dictionary) -> void:
	var health_bonus := int(config.get("player_health_bonus", 0))
	max_health = max(max_health + health_bonus, 40)
	current_health = max_health
	damage_taken_multiplier = max(float(config.get("player_damage_taken_multiplier", 1.0)), 0.1)

	var invincibility_bonus := float(config.get("player_invincibility_bonus", 0.0))
	invincibility_time = max(invincibility_time + invincibility_bonus, 0.2)

	var knockback_multiplier := float(config.get("player_knockback_multiplier", 1.0))
	hit_knockback_force = max(hit_knockback_force * knockback_multiplier, 80.0)
	health_changed.emit(current_health, max_health)


func take_damage(amount: int, source_position: Vector2 = global_position) -> bool:
	if _is_dead or _invincibility_left > 0.0:
		return false

	var scaled_amount := amount
	if amount > 0:
		scaled_amount = int(round(float(amount) * damage_taken_multiplier))
		if scaled_amount < 1:
			scaled_amount = 1

	current_health = max(current_health - scaled_amount, 0)
	_invincibility_left = invincibility_time
	damaged.emit(scaled_amount, current_health)
	health_changed.emit(current_health, max_health)

	_trigger_hit_feedback(source_position)

	if current_health <= 0:
		_die()

	return true


func heal(amount: int) -> void:
	if _is_dead or amount <= 0:
		return

	current_health = clamp(current_health + amount, 0, max_health)
	health_changed.emit(current_health, max_health)


func _trigger_hit_feedback(source_position: Vector2) -> void:
	_shake_intensity = 5.0

	var knockback := (global_position - source_position).normalized()
	if knockback == Vector2.ZERO:
		knockback = -_facing
	velocity += knockback * hit_knockback_force

	body_visual.modulate = Color(1.0, 0.5, 0.5)
	var tween := create_tween()
	tween.tween_property(body_visual, "modulate", Color(1.0, 1.0, 1.0), 0.2)


func _update_camera_shake(delta: float) -> void:
	if camera == null:
		return

	if _shake_intensity > 0.0:
		_shake_intensity = max(_shake_intensity - (delta * 40.0), 0.0)
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_intensity
	else:
		camera.offset = camera.offset.lerp(Vector2.ZERO, 0.35)


func get_attack_cooldown_ratio() -> float:
	if attack_cooldown <= 0.0:
		return 1.0
	return 1.0 - clamp(_attack_cooldown_left / attack_cooldown, 0.0, 1.0)


func _die() -> void:
	_is_dead = true
	if collider:
		collider.disabled = true
	died.emit()
