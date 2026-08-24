extends Node2D

const _INTERACT_RANGE := 64.0

var _player_near: bool  = false
var _prompt:      Label

func _ready() -> void:
	_build_prompt()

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
	_player_near    = global_position.distance_to(players[0].global_position) <= _INTERACT_RANGE
	_prompt.visible = _player_near

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _player_near and not DialogueManager.is_active():
		_on_interact()

func _on_interact() -> void:
	var es:   bool = I18nManager.get_language() == "es"
	var done: bool = DialogueManager.get_flag("jeicok_varek_discussion_done")
	if done:
		var lines_es := [{"speaker": "", "text": "(La puerta cede. El interior del Quince te espera.)"}]
		var lines_en := [{"speaker": "", "text": "(The door gives way. The interior of the XV awaits.)"}]
		DialogueManager.show_sequence(lines_es if es else lines_en)
	else:
		var lines_es := [{"speaker": "", "text": "(La puerta no se mueve.)"}]
		var lines_en := [{"speaker": "", "text": "(The door does not move.)"}]
		DialogueManager.show_sequence(lines_es if es else lines_en)
