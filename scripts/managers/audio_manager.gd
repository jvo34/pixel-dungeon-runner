extends Node
class_name AudioManager

signal sfx_requested(event_name: String)


func play_sfx(event_name: String) -> void:
	sfx_requested.emit(event_name)


func play_attack() -> void:
	play_sfx("attack")


func play_hit() -> void:
	play_sfx("hit")


func play_coin_pickup() -> void:
	play_sfx("coin_pickup")


func play_potion_pickup() -> void:
	play_sfx("potion_pickup")


func play_game_over() -> void:
	play_sfx("game_over")
