extends Node
class_name GameManager

enum GameState {
	MENU,
	PLAYING,
	PAUSED,
	GAME_OVER,
	VICTORY
}

const DUNGEON_SCENE := preload("res://scenes/levels/DungeonLevel.tscn")
const HUD_SCENE := preload("res://scenes/ui/HUD.tscn")
const PAUSE_MENU_SCENE := preload("res://scenes/ui/PauseMenu.tscn")
const MAIN_MENU_SCENE := preload("res://scenes/MainMenu.tscn")
const GAME_OVER_SCENE := preload("res://scenes/GameOver.tscn")
const VICTORY_SCENE := preload("res://scenes/Victory.tscn")
const SAVE_MANAGER_SCRIPT := preload("res://scripts/managers/save_manager.gd")
const DIFFICULTY_LABELS := {
	"easy": "Easy",
	"normal": "Normal",
	"hard": "Hard"
}
const DIFFICULTY_CONFIGS := {
	"easy": {
		"player_health_bonus": 25,
		"player_damage_taken_multiplier": 0.78,
		"player_invincibility_bonus": 0.16,
		"player_knockback_multiplier": 1.1,
		"enemy_health_multiplier": 0.86,
		"enemy_damage_multiplier": 0.78,
		"enemy_speed_multiplier": 0.92,
		"enemy_attack_cooldown_multiplier": 1.08,
		"score_multiplier": 0.9
	},
	"normal": {
		"player_health_bonus": 0,
		"player_damage_taken_multiplier": 1.0,
		"player_invincibility_bonus": 0.0,
		"player_knockback_multiplier": 1.0,
		"enemy_health_multiplier": 1.0,
		"enemy_damage_multiplier": 1.0,
		"enemy_speed_multiplier": 1.0,
		"enemy_attack_cooldown_multiplier": 1.0,
		"score_multiplier": 1.0
	},
	"hard": {
		"player_health_bonus": -10,
		"player_damage_taken_multiplier": 1.28,
		"player_invincibility_bonus": -0.12,
		"player_knockback_multiplier": 0.9,
		"enemy_health_multiplier": 1.18,
		"enemy_damage_multiplier": 1.22,
		"enemy_speed_multiplier": 1.12,
		"enemy_attack_cooldown_multiplier": 0.9,
		"score_multiplier": 1.2
	}
}

@onready var level_root: Node2D = $LevelRoot
@onready var ui_root: CanvasLayer = $UiRoot

var state: GameState = GameState.MENU
var current_level: Node2D
var current_player: Node2D
var hud: Control
var pause_menu: Control
var overlay_screen: Control

var score: int = 0
var enemies_remaining: int = 0
var current_room: String = ""
var current_objective: String = "Clear Northwest Chamber"

var save_data: Dictionary = {}
var best_score: int = 0
var best_clear_time: float = 0.0
var selected_difficulty_key: String = "normal"


func _ready() -> void:
	add_to_group("game_manager")
	randomize()
	_ensure_input_actions()
	load_save_data()
	_show_main_menu()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return

	if state == GameState.PLAYING:
		_pause_game()
		get_viewport().set_input_as_handled()
	elif state == GameState.PAUSED:
		_resume_game()
		get_viewport().set_input_as_handled()


func load_save_data() -> void:
	var save_manager = SAVE_MANAGER_SCRIPT.new()
	save_data = save_manager.load_save()
	best_score = int(save_data.get("best_score", 0))
	best_clear_time = float(save_data.get("best_clear_time", 0.0))


func _show_main_menu() -> void:
	get_tree().paused = false
	_cleanup_run()
	state = GameState.MENU

	var menu: Control = MAIN_MENU_SCENE.instantiate() as Control
	if menu == null:
		return

	if menu.has_signal("start_pressed"):
		menu.connect("start_pressed", Callable(self, "_start_new_run"))
	if menu.has_signal("quit_pressed"):
		menu.connect("quit_pressed", Callable(self, "_quit_game"))
	if menu.has_signal("difficulty_changed"):
		menu.connect("difficulty_changed", Callable(self, "_on_menu_difficulty_changed"))
	_show_overlay(menu)
	if menu.has_method("set_best_score"):
		menu.call("set_best_score", best_score)
	if menu.has_method("set_selected_difficulty"):
		menu.call("set_selected_difficulty", selected_difficulty_key)


func _quit_game() -> void:
	get_tree().quit()


func _start_new_run() -> void:
	get_tree().paused = false
	_clear_overlay()
	_cleanup_run()

	score = 0
	enemies_remaining = 0
	current_room = ""
	current_objective = "Clear Northwest Chamber"
	state = GameState.PLAYING

	current_level = DUNGEON_SCENE.instantiate() as Node2D
	if current_level == null:
		return
	if current_level.has_method("configure_difficulty"):
		current_level.call("configure_difficulty", selected_difficulty_key, _get_selected_difficulty_config())

	if current_level.has_signal("player_ready"):
		current_level.connect("player_ready", Callable(self, "_on_level_player_ready"))
	if current_level.has_signal("player_health_changed"):
		current_level.connect("player_health_changed", Callable(self, "_on_level_player_health_changed"))
	if current_level.has_signal("player_died"):
		current_level.connect("player_died", Callable(self, "_on_level_player_died"))
	if current_level.has_signal("score_changed"):
		current_level.connect("score_changed", Callable(self, "_on_level_score_changed"))
	if current_level.has_signal("enemies_remaining_changed"):
		current_level.connect("enemies_remaining_changed", Callable(self, "_on_level_enemies_remaining_changed"))
	if current_level.has_signal("room_changed"):
		current_level.connect("room_changed", Callable(self, "_on_level_room_changed"))
	if current_level.has_signal("objective_changed"):
		current_level.connect("objective_changed", Callable(self, "_on_level_objective_changed"))
	if current_level.has_signal("run_cleared"):
		current_level.connect("run_cleared", Callable(self, "_on_level_run_cleared"))
	level_root.add_child(current_level)

	hud = HUD_SCENE.instantiate() as Control
	if hud:
		ui_root.add_child(hud)
		if hud.has_method("set_score"):
			hud.call("set_score", score)
		if hud.has_method("set_enemies_remaining"):
			hud.call("set_enemies_remaining", enemies_remaining)
		if hud.has_method("set_room"):
			hud.call("set_room", current_room if current_room != "" else "Central Passage")
		if hud.has_method("set_difficulty"):
			hud.call("set_difficulty", _get_difficulty_label())
		if hud.has_method("set_objective"):
			hud.call("set_objective", current_objective)
		if current_player and hud.has_method("track_player"):
			hud.call("track_player", current_player)

	pause_menu = PAUSE_MENU_SCENE.instantiate() as Control
	if pause_menu:
		pause_menu.visible = false
		if pause_menu.has_signal("resume_pressed"):
			pause_menu.connect("resume_pressed", Callable(self, "_resume_game"))
		if pause_menu.has_signal("restart_pressed"):
			pause_menu.connect("restart_pressed", Callable(self, "_start_new_run"))
		if pause_menu.has_signal("menu_pressed"):
			pause_menu.connect("menu_pressed", Callable(self, "_show_main_menu"))
		ui_root.add_child(pause_menu)


func _pause_game() -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.PAUSED
	get_tree().paused = true
	if pause_menu:
		pause_menu.visible = true


func _resume_game() -> void:
	if state != GameState.PAUSED:
		return
	get_tree().paused = false
	state = GameState.PLAYING
	if pause_menu:
		pause_menu.visible = false


func _on_level_player_ready(player_ref: Node2D) -> void:
	current_player = player_ref
	if hud and hud.has_method("track_player"):
		hud.call("track_player", player_ref)


func _on_level_player_health_changed(current_health: int, max_health: int) -> void:
	if hud and hud.has_method("set_health"):
		hud.call("set_health", current_health, max_health)


func _on_level_player_died() -> void:
	if state == GameState.GAME_OVER or state == GameState.VICTORY:
		return
	_end_run(false, 0.0)


func _on_level_score_changed(new_score: int) -> void:
	score = new_score
	if hud and hud.has_method("set_score"):
		hud.call("set_score", score)


func _on_level_enemies_remaining_changed(count: int) -> void:
	enemies_remaining = count
	if hud and hud.has_method("set_enemies_remaining"):
		hud.call("set_enemies_remaining", enemies_remaining)


func _on_level_room_changed(room_name: String) -> void:
	current_room = room_name
	if hud and hud.has_method("set_room"):
		hud.call("set_room", current_room)


func _on_level_objective_changed(objective: String) -> void:
	current_objective = objective
	if hud and hud.has_method("set_objective"):
		hud.call("set_objective", current_objective)


func _on_menu_difficulty_changed(difficulty_key: String) -> void:
	if not DIFFICULTY_CONFIGS.has(difficulty_key):
		return
	selected_difficulty_key = difficulty_key


func _on_level_run_cleared(clear_time: float) -> void:
	if state == GameState.GAME_OVER or state == GameState.VICTORY:
		return
	_end_run(true, clear_time)


func _end_run(victory: bool, clear_time: float) -> void:
	get_tree().paused = false

	var final_time := clear_time
	if final_time <= 0.0 and current_level and current_level.has_method("get_elapsed_time"):
		final_time = float(current_level.call("get_elapsed_time"))

	var save_manager = SAVE_MANAGER_SCRIPT.new()
	save_data = save_manager.commit_run(score, final_time, victory)
	best_score = int(save_data.get("best_score", 0))
	best_clear_time = float(save_data.get("best_clear_time", 0.0))

	_cleanup_run()

	if victory:
		state = GameState.VICTORY
		_show_victory_screen(final_time)
	else:
		state = GameState.GAME_OVER
		_show_game_over_screen()


func _show_game_over_screen() -> void:
	var game_over_screen: Control = GAME_OVER_SCENE.instantiate() as Control
	if game_over_screen == null:
		return

	if game_over_screen.has_signal("restart_pressed"):
		game_over_screen.connect("restart_pressed", Callable(self, "_start_new_run"))
	if game_over_screen.has_signal("menu_pressed"):
		game_over_screen.connect("menu_pressed", Callable(self, "_show_main_menu"))
	_show_overlay(game_over_screen)
	if game_over_screen.has_method("set_results"):
		game_over_screen.call("set_results", score, best_score)


func _show_victory_screen(clear_time: float) -> void:
	var victory_screen: Control = VICTORY_SCENE.instantiate() as Control
	if victory_screen == null:
		return

	if victory_screen.has_signal("restart_pressed"):
		victory_screen.connect("restart_pressed", Callable(self, "_start_new_run"))
	if victory_screen.has_signal("menu_pressed"):
		victory_screen.connect("menu_pressed", Callable(self, "_show_main_menu"))
	_show_overlay(victory_screen)
	if victory_screen.has_method("set_results"):
		victory_screen.call("set_results", score, clear_time, best_score, best_clear_time)


func _show_overlay(screen: Control) -> void:
	_clear_overlay()
	overlay_screen = screen
	ui_root.add_child(overlay_screen)


func _clear_overlay() -> void:
	if overlay_screen and is_instance_valid(overlay_screen):
		overlay_screen.queue_free()
	overlay_screen = null


func _cleanup_run() -> void:
	if pause_menu and is_instance_valid(pause_menu):
		pause_menu.queue_free()
	pause_menu = null

	if hud and is_instance_valid(hud):
		hud.queue_free()
	hud = null

	if current_level and is_instance_valid(current_level):
		current_level.queue_free()
	current_level = null
	current_player = null


func _ensure_input_actions() -> void:
	_bind_action_keys("move_up", [KEY_W, KEY_UP])
	_bind_action_keys("move_down", [KEY_S, KEY_DOWN])
	_bind_action_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_action_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_action_keys("attack", [KEY_SPACE])
	_bind_action_mouse("attack_mouse", [MOUSE_BUTTON_LEFT])
	_bind_action_keys("dash", [KEY_SHIFT])
	_bind_action_keys("interact", [KEY_E])
	_bind_action_keys("pause", [KEY_ESCAPE])


func _bind_action_keys(action_name: StringName, keycodes: Array[int]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for keycode in keycodes:
		_add_key_binding(action_name, keycode)


func _bind_action_mouse(action_name: StringName, button_indexes: Array[int]) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for button_index in button_indexes:
		_add_mouse_binding(action_name, button_index)


func _add_key_binding(action_name: StringName, keycode: int) -> void:
	for existing_event in InputMap.action_get_events(action_name):
		if existing_event is InputEventKey and existing_event.physical_keycode == keycode:
			return

	var key_event := InputEventKey.new()
	key_event.keycode = keycode
	key_event.physical_keycode = keycode
	InputMap.action_add_event(action_name, key_event)


func _add_mouse_binding(action_name: StringName, button_index: int) -> void:
	for existing_event in InputMap.action_get_events(action_name):
		if existing_event is InputEventMouseButton and existing_event.button_index == button_index:
			return

	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = button_index
	InputMap.action_add_event(action_name, mouse_event)


func _get_selected_difficulty_config() -> Dictionary:
	var config_variant: Variant = DIFFICULTY_CONFIGS.get(selected_difficulty_key, DIFFICULTY_CONFIGS["normal"])
	if typeof(config_variant) != TYPE_DICTIONARY:
		return {}
	return (config_variant as Dictionary).duplicate(true)


func _get_difficulty_label() -> String:
	var label_variant: Variant = DIFFICULTY_LABELS.get(selected_difficulty_key, "Normal")
	return str(label_variant)
