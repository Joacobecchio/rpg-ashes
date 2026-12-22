extends Node

signal scene_changed(scene_name: String)
signal game_paused(is_paused: bool)

enum GameState { MENU, PLAYING, PAUSED, CUTSCENE, LOADING }

var current_state: GameState = GameState.MENU
var player_data: Dictionary = {}
var player_stats: Dictionary = {}
var is_new_game: bool = true
var save_applied: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func change_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)
	scene_changed.emit(path)

func pause(value: bool) -> void:
	get_tree().paused = value
	current_state = GameState.PAUSED if value else GameState.PLAYING
	game_paused.emit(value)

func set_player_data(data: Dictionary) -> void:
	player_data = data

func get_player_data() -> Dictionary:
	return player_data

func set_runtime_stats(stats: Dictionary) -> void:
	player_stats = stats

func get_runtime_stats() -> Dictionary:
	return player_stats

func has_runtime_stats() -> bool:
	return not player_stats.is_empty()

func clear_runtime_stats() -> void:
	player_stats = {}
