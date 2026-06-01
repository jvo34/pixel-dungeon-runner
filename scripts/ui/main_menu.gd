extends Control
class_name MainMenuScreen

signal start_pressed
signal quit_pressed
signal difficulty_changed(difficulty_key: String)

const DIFFICULTY_KEYS := ["easy", "normal", "hard"]

@onready var best_score_label: Label = $CenterContainer/PanelContainer/VBoxContainer/BestScoreLabel
@onready var difficulty_option: OptionButton = $CenterContainer/PanelContainer/VBoxContainer/DifficultyRow/DifficultyOption
@onready var start_button: Button = $CenterContainer/PanelContainer/VBoxContainer/StartButton
@onready var quit_button: Button = $CenterContainer/PanelContainer/VBoxContainer/QuitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_difficulty_options()
	start_button.pressed.connect(func() -> void: start_pressed.emit())
	quit_button.pressed.connect(func() -> void: quit_pressed.emit())


func set_best_score(best_score: int) -> void:
	best_score_label.text = "Best Score: %d" % best_score


func set_selected_difficulty(difficulty_key: String) -> void:
	for i in DIFFICULTY_KEYS.size():
		if DIFFICULTY_KEYS[i] == difficulty_key:
			difficulty_option.select(i)
			return
	difficulty_option.select(1)


func _setup_difficulty_options() -> void:
	difficulty_option.clear()
	difficulty_option.add_item("Easy")
	difficulty_option.add_item("Normal")
	difficulty_option.add_item("Hard")
	difficulty_option.select(1)
	difficulty_option.item_selected.connect(_on_difficulty_selected)


func _on_difficulty_selected(index: int) -> void:
	if index < 0 or index >= DIFFICULTY_KEYS.size():
		return
	difficulty_changed.emit(DIFFICULTY_KEYS[index])
