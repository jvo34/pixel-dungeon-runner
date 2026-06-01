extends Area2D
class_name LootBase

signal collected(loot: LootBase, collector: Node2D)

@onready var prompt_label: Label = $PromptLabel

var can_collect: bool = false
var collector: Node2D


func _ready() -> void:
	add_to_group("loot")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if prompt_label:
		prompt_label.visible = false


func _process(_delta: float) -> void:
	if can_collect and collector and Input.is_action_just_pressed("interact"):
		_collect()


func _collect() -> void:
	collected.emit(self, collector)
	queue_free()


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	can_collect = true
	collector = body as Node2D
	if prompt_label:
		prompt_label.visible = true


func _on_body_exited(body: Node) -> void:
	if body != collector:
		return
	can_collect = false
	collector = null
	if prompt_label:
		prompt_label.visible = false
