extends Node

signal scene_changed(scene_name: String)
signal game_paused(is_paused: bool)

enum GameState { MENU, PLAYING, PAUSED, CUTSCENE, LOADING }

const HITSTOP_DEFAULT_DURATION := 0.06
const HITSTOP_TIME_SCALE       := 0.05
const HITSTOP_COOLDOWN_MS      := 140

var current_state: GameState = GameState.MENU
var player_data: Dictionary = {}
var player_stats: Dictionary = {}
var is_new_game: bool = true
var save_applied: bool = false

var _hitstop_active: bool = false
var _hitstop_cooldown_until_ms: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func change_scene(path: String) -> void:
	Engine.time_scale = 1.0
	_hitstop_active = false
	get_tree().change_scene_to_file(path)
	scene_changed.emit(path)

func trigger_hitstop(duration: float = HITSTOP_DEFAULT_DURATION, scale: float = HITSTOP_TIME_SCALE) -> void:
	var now_ms := Time.get_ticks_msec()
	if _hitstop_active or now_ms < _hitstop_cooldown_until_ms:
		return
	_hitstop_active = true
	Engine.time_scale = scale
	# ignore_time_scale = true + process_always = true evita congelar el timer
	# aunque el jugador abra el menú de pausa en medio del hitstop.
	var timer := get_tree().create_timer(duration, true, false, true)
	timer.timeout.connect(_end_hitstop, CONNECT_ONE_SHOT)

func _end_hitstop() -> void:
	Engine.time_scale = 1.0
	_hitstop_active = false
	_hitstop_cooldown_until_ms = Time.get_ticks_msec() + HITSTOP_COOLDOWN_MS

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
