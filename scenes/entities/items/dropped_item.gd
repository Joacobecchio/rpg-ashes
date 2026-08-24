extends Node2D

const PICKUP_RANGE := 50.0

var item_id:      String = ""
var _prompt:      Label
var _player_near: bool   = false

func _ready() -> void:
	_build_visuals()

func _build_visuals() -> void:
	var color: Color = InventorySystem.get_rarity_color(item_id)

	var shadow          := ColorRect.new()
	shadow.size          = Vector2(16, 16)
	shadow.position      = Vector2(-8, -8)
	shadow.color         = Color(color.r, color.g, color.b, 0.20)
	add_child(shadow)

	var rect          := ColorRect.new()
	rect.size          = Vector2(10, 10)
	rect.position      = Vector2(-5, -5)
	rect.color         = color
	add_child(rect)

	var name_lbl := Label.new()
	name_lbl.text     = InventorySystem.item_name(item_id)
	name_lbl.position = Vector2(-45, -24)
	name_lbl.add_theme_font_size_override("font_size", 11)
	name_lbl.add_theme_color_override("font_color", color)
	add_child(name_lbl)

	_prompt          = Label.new()
	_prompt.text     = "[ F ]"
	_prompt.position = Vector2(-12, 12)
	_prompt.visible  = false
	_prompt.add_theme_font_size_override("font_size", 11)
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
	_player_near    = global_position.distance_to(players[0].global_position) <= PICKUP_RANGE
	_prompt.visible = _player_near

func _unhandled_input(event: InputEvent) -> void:
	if not _player_near or not event.is_action_pressed("interact"):
		return
	if DialogueManager.is_active():
		return
	if InventorySystem.add_item(item_id):
		queue_free()
	else:
		InventorySystem.show_bag_full_notification()
