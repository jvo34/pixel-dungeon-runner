extends Control
class_name VictoryScreen

signal restart_pressed
signal menu_pressed

@onready var score_label: Label = $CenterContainer/PanelContainer/VBoxContainer/ScoreLabel
@onready var time_label: Label = $CenterContainer/PanelContainer/VBoxContainer/TimeLabel
@onready var best_score_label: Label = $CenterContainer/PanelContainer/VBoxContainer/BestScoreLabel
@onready var best_time_label: Label = $CenterContainer/PanelContainer/VBoxContainer/BestTimeLabel
@onready var restart_button: Button = $CenterContainer/PanelContainer/VBoxContainer/RestartButton
@onready var menu_button: Button = $CenterContainer/PanelContainer/VBoxContainer/MenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	restart_button.pressed.connect(func() -> void: restart_pressed.emit())
	menu_button.pressed.connect(func() -> void: menu_pressed.emit())


func set_results(score: int, clear_time: float, best_score: int, best_time: float) -> void:
	score_label.text = "Final Score: %d" % score
	time_label.text = "Clear Time: %s" % _format_time(clear_time)
	best_score_label.text = "Best Score: %d" % best_score
	best_time_label.text = "Best Time: %s" % (_format_time(best_time) if best_time > 0.0 else "--:--")


func _format_time(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	var remainder := seconds - (minutes * 60.0)
	return "%02d:%05.2f" % [minutes, remainder]
