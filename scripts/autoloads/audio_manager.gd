extends Node

# Sistema de audio mínimo para M1 (B2): 1 pista ambiente + 8 SFX.
# Funciona sobre el bus Master sin requerir configuración previa de buses;
# los archivos en assets/audio/ se pueden reemplazar 1:1 sin tocar código.

signal mute_changed(is_muted: bool)

const AMBIENT_PATH := "res://assets/audio/ambient_ash.wav"
const AMBIENT_DB   := -14.0
const SFX_BASE_DB  := -4.0
const POOL_SIZE    := 6

const SFX_PATHS: Dictionary = {
	"swing":       "res://assets/audio/sfx/sfx_swing.wav",
	"hit":         "res://assets/audio/sfx/sfx_hit.wav",
	"crit":        "res://assets/audio/sfx/sfx_crit.wav",
	"player_hurt": "res://assets/audio/sfx/sfx_player_hurt.wav",
	"death":       "res://assets/audio/sfx/sfx_death.wav",
	"ui_click":    "res://assets/audio/sfx/sfx_ui_click.wav",
	"item_pickup": "res://assets/audio/sfx/sfx_item_pickup.wav",
	"ending":      "res://assets/audio/sfx/sfx_ending.wav",
}

var _ambient_player: AudioStreamPlayer
var _sfx_pool:       Array[AudioStreamPlayer] = []
var _pool_idx:       int = 0
var _cache:          Dictionary = {}
var _warned:         Dictionary = {}
var _muted:          bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_players()
	start_ambient()

func _build_players() -> void:
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.volume_db = -40.0
	_ambient_player.finished.connect(_on_ambient_finished)
	add_child(_ambient_player)

	for _i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)

func start_ambient() -> void:
	var stream := _load_stream(AMBIENT_PATH)
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode  = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end   = int(round(wav.get_length() * wav.mix_rate))
	_ambient_player.stream = stream
	_ambient_player.volume_db = -80.0 if _muted else -34.0
	_ambient_player.play()
	if not _muted:
		var tween := create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(_ambient_player, "volume_db", AMBIENT_DB, 1.2)

func stop_ambient() -> void:
	if _ambient_player and _ambient_player.playing:
		_ambient_player.stop()

func play_sfx(sfx_id: String, pitch_jitter: float = 0.06, volume_offset_db: float = 0.0) -> void:
	if _muted:
		return
	var path: String = String(SFX_PATHS.get(sfx_id, ""))
	if path.is_empty():
		return
	var stream := _load_stream(path)
	if stream == null or _sfx_pool.is_empty():
		return
	var player := _acquire_sfx_player()
	player.stream      = stream
	player.volume_db   = SFX_BASE_DB + volume_offset_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()

func set_muted(value: bool) -> void:
	if _muted == value:
		return
	_muted = value
	if _ambient_player:
		_ambient_player.volume_db = -80.0 if _muted else AMBIENT_DB
	if _muted:
		for p in _sfx_pool:
			p.stop()
	mute_changed.emit(_muted)

func toggle_mute() -> bool:
	set_muted(not _muted)
	return _muted

func is_muted() -> bool:
	return _muted

# ── Interno ───────────────────────────────────────────────────────────────────

func _on_ambient_finished() -> void:
	if _ambient_player and _ambient_player.stream != null:
		_ambient_player.play()

func _acquire_sfx_player() -> AudioStreamPlayer:
	for p in _sfx_pool:
		if not p.playing:
			return p
	var chosen := _sfx_pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _sfx_pool.size()
	return chosen

func _load_stream(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	if not ResourceLoader.exists(path):
		if not _warned.has(path):
			_warned[path] = true
			push_warning("AudioManager: archivo de audio no encontrado: %s" % path)
		return null
	var stream := load(path) as AudioStream
	if stream:
		_cache[path] = stream
	return stream
