extends Node2D

@export var line1_es: String = "Sigue."
@export var line1_en: String = "Move along."
@export var line2_es: String = ""
@export var line2_en: String = ""

const _GUARD_TEX := "res://assets/images/tilesets/epic-rpg/village/Epic RPG World - The Village V2.1/NPCs/villager/male/skin1/villager-cloth3-idle.png"
const _INTERACT_RANGE := 70.0
const _SCALE           := 1.5

var _talks:       int   = 0
var _player_near: bool  = false
var _prompt:      Label

func _ready() -> void:
	_build_sprite()
	_build_prompt()

func _build_sprite() -> void:
	var tex := load(_GUARD_TEX) as Texture2D
	if not tex:
		return
	var sprite          := AnimatedSprite2D.new()
	sprite.scale         = Vector2(_SCALE, _SCALE)
	var frames           := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	frames.set_animation_speed("idle", 5.0)
	for i in 10:
		var a        := AtlasTexture.new()
		a.atlas       = tex
		a.region      = Rect2(i * 160, 0, 160, 160)
		frames.add_frame("idle", a)
	sprite.sprite_frames = frames
	sprite.play("idle")
	add_child(sprite)

func _build_prompt() -> void:
	_prompt          = Label.new()
	_prompt.text     = "[ F ]"
	_prompt.position = Vector2(-14, -82)
	_prompt.visible  = false
	_prompt.add_theme_font_size_override("font_size", 12)
	_prompt.add_theme_color_override("font_color", Color(0.98, 0.92, 0.55))
	add_child(_prompt)

func _process(_delta: float) -> void:
	if DialogueManager.is_active():
		_prompt.visible = false
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		_prompt.visible = false
		return
	_player_near    = global_position.distance_to(players[0].global_position) <= _INTERACT_RANGE
	_prompt.visible = _player_near

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _player_near and not DialogueManager.is_active():
		_on_interact()

func _on_interact() -> void:
	_talks += 1
	var es:   bool   = I18nManager.get_language() == "es"
	var text: String
	if _talks == 1 or line2_es.is_empty():
		text = line1_es if es else line1_en
	else:
		text = line2_es if es else line2_en
	DialogueManager.show_sequence([{"speaker": "GUARDIA", "text": text}])
