extends Node2D

const INTERACT_RANGE := 70.0

var _player_near: bool  = false
var _prompt:      Label

func _ready() -> void:
	_build_visual()
	_build_prompt()

func _build_visual() -> void:
	var gate          := ColorRect.new()
	gate.size          = Vector2(60, 20)
	gate.position      = Vector2(-30, -10)
	gate.color         = Color(0.30, 0.25, 0.18)
	add_child(gate)

	var arch          := ColorRect.new()
	arch.size          = Vector2(60, 6)
	arch.position      = Vector2(-30, -16)
	arch.color         = Color(0.50, 0.42, 0.25)
	add_child(arch)

	var lbl         := Label.new()
	lbl.text         = "Norte" if I18nManager.get_language() == "es" else "North"
	lbl.position     = Vector2(-16, -32)
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color(0.75, 0.68, 0.48))
	add_child(lbl)

func _build_prompt() -> void:
	_prompt          = Label.new()
	_prompt.text     = "[ F ]"
	_prompt.position = Vector2(-14, -52)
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
	_player_near    = global_position.distance_to(players[0].global_position) <= INTERACT_RANGE
	_prompt.visible = _player_near

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _player_near and not DialogueManager.is_active():
		_on_interact()

func _on_interact() -> void:
	Transition.to_scene("res://scenes/world/varek_camp/varek_camp.tscn")
