extends RefCounted
class_name SaveManager

const SAVE_PATH := "user://save_data.json"
const DEFAULT_SAVE := {
	"best_score": 0,
	"best_clear_time": 0.0
}

func load_save() -> Dictionary:
	var save_data := DEFAULT_SAVE.duplicate(true)
	if not FileAccess.file_exists(SAVE_PATH):
		return save_data

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return save_data

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return save_data

	save_data.merge(parsed as Dictionary, true)
	save_data["best_score"] = int(save_data.get("best_score", 0))
	save_data["best_clear_time"] = float(save_data.get("best_clear_time", 0.0))
	return save_data


func save_save(save_data: Dictionary) -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(save_data))


func commit_run(score: int, clear_time: float, was_victory: bool) -> Dictionary:
	var save_data := load_save()
	if score > int(save_data.get("best_score", 0)):
		save_data["best_score"] = score

	if was_victory and clear_time > 0.0:
		var best_time := float(save_data.get("best_clear_time", 0.0))
		if best_time <= 0.0 or clear_time < best_time:
			save_data["best_clear_time"] = clear_time

	save_save(save_data)
	return save_data
