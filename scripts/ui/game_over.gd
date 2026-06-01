extends Control
class_name GameOverScreen

signal restart_pressed
signal menu_pressed

@onready var score_label: Label = $CenterContainer/PanelContainer/VBoxContainer/ScoreLabel
@onready var best_score_label: Label = $CenterContainer/PanelContainer/VBoxContainer/BestScoreLabel
@onready var restart_button: Button = $CenterContainer/PanelContainer/VBoxContainer/RestartButton
@onready var menu_button: Button = $CenterContainer/PanelContainer/VBoxContainer/MenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())


func set_results(score: int, best_score: int) -> void:
	score_label.text = "Final Score: %d" % score
	best_score_label.text = "Best Score: %d" % best_score
