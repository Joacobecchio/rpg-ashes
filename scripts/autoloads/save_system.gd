extends Node

const SAVE_PATH := "user://savegame.json"

const _INT_STAT_KEYS := [
	"level", "xp", "xp_to_next",
	"hp", "max_hp", "mp", "max_mp",
	"atk", "dex", "mag", "vit", "armor", "mres",
]
const _INT_FLAG_KEYS := [
	"jeicok_talks", "jeicok_quest_state", "varek_gold", "bastion_fragments",
]

func save(player: Node) -> void:
	var data := {
		"position":  { "x": player.global_position.x, "y": player.global_position.y },
		"scene":     player.get_tree().current_scene.scene_file_path,
		"stats":     player.stats.duplicate(),
		"inventory": InventorySystem.get_save_data(),
		"flags":     DialogueManager.flags.duplicate(),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func load_data() -> Dictionary:
	if not has_save():
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	_normalize_loaded_ints(parsed)
	return parsed

func _normalize_loaded_ints(data: Dictionary) -> void:
	if data.get("stats") is Dictionary:
		var s: Dictionary = data["stats"]
		for key in _INT_STAT_KEYS:
			if s.has(key) and (s[key] is float or s[key] is int):
				s[key] = roundi(s[key])
	if data.get("flags") is Dictionary:
		var f: Dictionary = data["flags"]
		for key in _INT_FLAG_KEYS:
			if f.has(key) and (f[key] is float or f[key] is int):
				f[key] = roundi(f[key])

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
