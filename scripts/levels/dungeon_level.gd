extends Node2D
class_name DungeonLevel

signal player_ready(player)
signal player_health_changed(current_health: int, max_health: int)
signal player_died
signal score_changed(score: int)
signal enemies_remaining_changed(count: int)
signal room_changed(room_name: String)
signal objective_changed(objective: String)
signal run_cleared(clear_time: float)

const SLIME_SCENE := preload("res://scenes/enemies/Slime.tscn")
const BAT_SCENE := preload("res://scenes/enemies/Bat.tscn")
const COIN_SCENE := preload("res://scenes/loot/Coin.tscn")
const POTION_SCENE := preload("res://scenes/loot/HealthPotion.tscn")
const STAGE_ORDER := ["Northwest Chamber", "Northeast Vault", "South Catacomb"]

@onready var background_root: Node2D = $Background
@onready var walls_root: Node2D = $Walls
@onready var player: Node2D = $Entities/Player
@onready var enemy_spawns: Node2D = $SpawnPoints/EnemySpawns
@onready var loot_spawns: Node2D = $SpawnPoints/LootSpawns
@onready var enemies_root: Node2D = $Entities/Enemies
@onready var loot_root: Node2D = $Entities/Loot

var run_start_time: float = 0.0
var score: int = 0
var enemies_remaining: int = 0
var _run_finished: bool = false
var _current_room: String = ""
var _current_objective: String = ""
var difficulty_key: String = "normal"
var difficulty_config: Dictionary = {}
var score_multiplier: float = 1.0
var stage_spawn_markers: Array = []
var current_stage_index: int = 0
var stage_enemy_remaining: int = 0
var gate_nodes: Dictionary = {}
var gates_root: Node2D


func configure_difficulty(new_difficulty_key: String, config: Dictionary) -> void:
	difficulty_key = new_difficulty_key
	difficulty_config = config.duplicate(true)
	score_multiplier = max(float(difficulty_config.get("score_multiplier", 1.0)), 0.1)


func _ready() -> void:
	run_start_time = Time.get_ticks_msec() / 1000.0
	_create_wall_visuals()
	_create_gates()
	_update_gate_state()
	_apply_player_difficulty()
	_connect_player_signals()
	_spawn_enemies()
	_spawn_initial_loot()
	_configure_camera_limits()

	score_changed.emit(score)
	enemies_remaining_changed.emit(enemies_remaining)
	player_health_changed.emit(int(player.get("current_health")), int(player.get("max_health")))
	_update_room_name(true)
	_set_objective("Clear %s" % STAGE_ORDER[current_stage_index])
	player_ready.emit(player)


func _process(_delta: float) -> void:
	if _run_finished:
		return
	_update_room_name(false)


func _connect_player_signals() -> void:
	if player.has_signal("health_changed"):
		player.connect("health_changed", Callable(self, "_on_player_health_changed"))
	if player.has_signal("died"):
		player.connect("died", Callable(self, "_on_player_died"))


func _spawn_enemies() -> void:
	_collect_stage_spawn_markers()
	current_stage_index = 0
	stage_enemy_remaining = 0
	enemies_remaining = 0
	for stage_markers in stage_spawn_markers:
		enemies_remaining += (stage_markers as Array).size()

	_spawn_stage_enemies(current_stage_index)


func _spawn_initial_loot() -> void:
	for marker in loot_spawns.get_children():
		if not (marker is Marker2D):
			continue

		var marker_node := marker as Marker2D
		var scene_to_spawn: PackedScene = COIN_SCENE
		if marker_node.name.to_lower().contains("potion"):
			scene_to_spawn = POTION_SCENE

		_spawn_loot(scene_to_spawn, marker_node.global_position)


func _spawn_loot(scene_to_spawn: PackedScene, world_position: Vector2) -> void:
	var loot: Area2D = scene_to_spawn.instantiate() as Area2D
	if loot == null:
		return

	loot_root.add_child(loot)
	loot.global_position = world_position
	if loot.has_signal("collected"):
		loot.connect("collected", Callable(self, "_on_loot_collected"))


func _on_enemy_died(enemy: Node) -> void:
	if _run_finished:
		return

	if enemy.has_method("get_score_value"):
		var base_score := int(enemy.call("get_score_value"))
		add_bonus_score(_apply_score_multiplier(base_score))

	if enemy.has_method("should_drop_loot") and bool(enemy.call("should_drop_loot")):
		var enemy_node: Node2D = enemy as Node2D
		if enemy_node:
			var drop_type: String = str(enemy.call("get_drop_type"))
			if drop_type == "potion":
				_spawn_loot(POTION_SCENE, enemy_node.global_position)
			else:
				_spawn_loot(COIN_SCENE, enemy_node.global_position)

	enemies_remaining = max(enemies_remaining - 1, 0)
	stage_enemy_remaining = max(stage_enemy_remaining - 1, 0)
	enemies_remaining_changed.emit(enemies_remaining)

	if stage_enemy_remaining <= 0:
		_advance_stage()


func _on_loot_collected(loot: Node, collector: Node2D) -> void:
	if collector == null or not collector.is_in_group("player"):
		return

	if loot.has_method("get_value"):
		add_bonus_score(int(loot.call("get_value")))
	elif loot.has_method("get_heal_amount") and player.has_method("heal"):
		player.call("heal", int(loot.call("get_heal_amount")))


func add_bonus_score(amount: int) -> void:
	score += max(amount, 0)
	score_changed.emit(score)


func _apply_player_difficulty() -> void:
	if player == null:
		return
	if player.has_method("apply_difficulty"):
		player.call("apply_difficulty", difficulty_config)


func _apply_score_multiplier(base_score: int) -> int:
	var scaled_score := float(base_score) * score_multiplier
	if scaled_score < 1.0:
		scaled_score = 1.0
	return int(round(scaled_score))


func _collect_stage_spawn_markers() -> void:
	stage_spawn_markers.clear()
	for _i in STAGE_ORDER.size():
		stage_spawn_markers.append([])

	for marker in enemy_spawns.get_children():
		if not (marker is Marker2D):
			continue
		var marker_node := marker as Marker2D
		var stage_index := _stage_index_for_position(marker_node.global_position)
		(stage_spawn_markers[stage_index] as Array).append(marker_node)


func _spawn_stage_enemies(stage_index: int) -> void:
	if stage_index < 0 or stage_index >= stage_spawn_markers.size():
		return

	stage_enemy_remaining = 0
	var stage_markers: Array = stage_spawn_markers[stage_index] as Array
	for marker_node in stage_markers:
		var scene_to_spawn: PackedScene = SLIME_SCENE
		if (marker_node as Marker2D).name.to_lower().contains("bat"):
			scene_to_spawn = BAT_SCENE

		var enemy: Node2D = scene_to_spawn.instantiate() as Node2D
		if enemy == null:
			continue
		if enemy.has_method("apply_difficulty"):
			enemy.call("apply_difficulty", difficulty_config)

		enemies_root.add_child(enemy)
		enemy.global_position = (marker_node as Marker2D).global_position
		if enemy.has_method("setup_player"):
			enemy.call("setup_player", player)
		if enemy.has_signal("died"):
			enemy.connect("died", Callable(self, "_on_enemy_died"))
		stage_enemy_remaining += 1

	if stage_enemy_remaining <= 0:
		_advance_stage()


func _advance_stage() -> void:
	if _run_finished:
		return

	if enemies_remaining <= 0:
		_run_finished = true
		_set_objective("Dungeon cleared! Return to the exit.")
		run_cleared.emit(get_elapsed_time())
		return

	current_stage_index = min(current_stage_index + 1, STAGE_ORDER.size() - 1)
	_update_gate_state()
	_set_objective("Clear %s" % STAGE_ORDER[current_stage_index])
	_spawn_stage_enemies(current_stage_index)


func _stage_index_for_position(position: Vector2) -> int:
	var room_name := _room_name_for_position(position)
	var index := STAGE_ORDER.find(room_name)
	if index < 0:
		return 0
	return index


func _set_objective(objective: String) -> void:
	if objective == _current_objective:
		return
	_current_objective = objective
	objective_changed.emit(_current_objective)


func _create_wall_visuals() -> void:
	if background_root == null or walls_root == null:
		return

	var visuals_root := Node2D.new()
	visuals_root.name = "WallVisuals"
	background_root.add_child(visuals_root)

	for wall_node in walls_root.get_children():
		if not (wall_node is StaticBody2D):
			continue
		var wall_body := wall_node as StaticBody2D
		var collision := wall_body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if collision == null:
			continue
		var rect_shape := collision.shape as RectangleShape2D
		if rect_shape == null:
			continue

		var wall_visual := Polygon2D.new()
		wall_visual.color = Color(0.2, 0.22, 0.26, 1.0)
		var half := rect_shape.size * 0.5
		wall_visual.polygon = PackedVector2Array([
			Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y),
			Vector2(half.x, half.y),
			Vector2(-half.x, half.y)
		])
		wall_visual.global_position = wall_body.global_position + collision.position
		visuals_root.add_child(wall_visual)


func _create_gates() -> void:
	gates_root = Node2D.new()
	gates_root.name = "GateSystem"
	add_child(gates_root)

	_create_gate("nw_to_ne", Vector2(800.0, 510.0), Vector2(24.0, 140.0))
	_create_gate("top_to_south", Vector2(800.0, 600.0), Vector2(620.0, 24.0))


func _create_gate(gate_key: String, world_position: Vector2, size: Vector2) -> void:
	var gate_body := StaticBody2D.new()
	gate_body.name = gate_key
	gate_body.collision_layer = 2
	gate_body.collision_mask = 0
	gate_body.global_position = world_position

	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = size
	collision.shape = rect_shape
	gate_body.add_child(collision)

	var visual := Polygon2D.new()
	visual.name = "Visual"
	visual.color = Color(0.35, 0.24, 0.16, 1.0)
	var half := size * 0.5
	visual.polygon = PackedVector2Array([
		Vector2(-half.x, -half.y),
		Vector2(half.x, -half.y),
		Vector2(half.x, half.y),
		Vector2(-half.x, half.y)
	])
	gate_body.add_child(visual)

	gates_root.add_child(gate_body)
	gate_nodes[gate_key] = gate_body


func _update_gate_state() -> void:
	_set_gate_enabled("nw_to_ne", current_stage_index < 1)
	_set_gate_enabled("top_to_south", current_stage_index < 2)


func _set_gate_enabled(gate_key: String, enabled: bool) -> void:
	if not gate_nodes.has(gate_key):
		return
	var gate_body := gate_nodes[gate_key] as StaticBody2D
	if gate_body == null:
		return

	var collision := gate_body.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision:
		collision.disabled = not enabled

	var visual := gate_body.get_node_or_null("Visual") as Polygon2D
	if visual:
		visual.visible = enabled


func _on_player_health_changed(current_health: int, max_health: int) -> void:
	player_health_changed.emit(current_health, max_health)


func _on_player_died() -> void:
	if _run_finished:
		return
	_run_finished = true
	player_died.emit()


func _update_room_name(force_emit: bool) -> void:
	var room_name := _room_name_for_position(player.global_position)
	if room_name == _current_room and not force_emit:
		return
	_current_room = room_name
	room_changed.emit(_current_room)


func _room_name_for_position(position: Vector2) -> String:
	if Rect2(0.0, 0.0, 780.0, 580.0).has_point(position):
		return "Northwest Chamber"
	if Rect2(820.0, 0.0, 780.0, 580.0).has_point(position):
		return "Northeast Vault"
	if Rect2(0.0, 620.0, 1600.0, 580.0).has_point(position):
		return "South Catacomb"
	return "Central Passage"


func _configure_camera_limits() -> void:
	var player_camera := player.get_node_or_null("Camera2D") as Camera2D
	if player_camera == null:
		return

	player_camera.limit_left = 0
	player_camera.limit_top = 0
	player_camera.limit_right = 1600
	player_camera.limit_bottom = 1200


func get_elapsed_time() -> float:
	return max((Time.get_ticks_msec() / 1000.0) - run_start_time, 0.0)
