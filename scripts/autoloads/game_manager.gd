extends Node

const QuestEndings = preload("res://scripts/systems/quest_endings.gd")
const ENDING_SCREEN_SCENE := "res://scenes/ui/ending/ending_screen.tscn"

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
var _ending_ui: Node = null
var _ending_open: bool = false
var _ending_pending: bool = false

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

func is_ending_open() -> bool:
	return _ending_open

func trigger_quest_ending(path_id: String, delay: float = 0.6) -> void:
	var already_shown := String(DialogueManager.get_flag("demo_ending_shown"))
	if _ending_open or _ending_pending or not QuestEndings.should_show(path_id, already_shown):
		return
	_ending_pending = true
	DialogueManager.set_flag("demo_ending_shown", path_id)
	var timer := get_tree().create_timer(delay, true, false, true)
	timer.timeout.connect(_open_quest_ending.bind(path_id), CONNECT_ONE_SHOT)

func _open_quest_ending(path_id: String) -> void:
	_ending_pending = false
	if get_tree().get_nodes_in_group("player").is_empty():
		return
	if InventorySystem.is_open:
		InventorySystem.toggle_ui()
	if PauseSystem.is_open:
		PauseSystem.toggle()
	if _ending_ui == null:
		var packed = load(ENDING_SCREEN_SCENE)
		if packed == null:
			return
		_ending_ui = packed.instantiate()
		get_tree().root.add_child(_ending_ui)
	_ending_open = true
	get_tree().paused = true
	current_state = GameState.CUTSCENE
	_ending_ui.show_ending(path_id)

func close_quest_ending() -> void:
	_ending_open = false
	get_tree().paused = false
	current_state = GameState.PLAYING
