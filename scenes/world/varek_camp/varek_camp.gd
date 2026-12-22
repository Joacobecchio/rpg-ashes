extends Node2D

const SOUTH_EXIT_Y := 640.0

var _exit_active:   bool  = false
var _exit_prompt:   Label = null
var _exit_near:     bool  = false

const EXIT_POS := Vector2(430, 620)
const CAMP_W   := 1280.0
const CAMP_H   := 720.0
const TOP_WALL_Y := 134.0

func _ready() -> void:
	_build_background()
	_build_boundary_walls()
	_build_exit_marker()
	call_deferred("_apply_camera_limits")
	_exit_active = true

func _build_boundary_walls() -> void:
	var t := 32.0
	var walls := [
		[Vector2(CAMP_W * 0.5, TOP_WALL_Y - t * 0.5), Vector2(CAMP_W + t * 2.0, t)],
		[Vector2(CAMP_W * 0.5, CAMP_H + t * 0.5),     Vector2(CAMP_W + t * 2.0, t)],
		[Vector2(-t * 0.5,     CAMP_H * 0.5),         Vector2(t, CAMP_H)],
		[Vector2(CAMP_W + t * 0.5, CAMP_H * 0.5),     Vector2(t, CAMP_H)],
	]
	for data in walls:
		var body  := StaticBody2D.new()
		body.position = data[0]
		var shape := CollisionShape2D.new()
		var rect  := RectangleShape2D.new()
		rect.size = data[1]
		shape.shape = rect
		body.add_child(shape)
		add_child(body)

func _apply_camera_limits() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var cam := players[0].get_node_or_null("Camera2D")
	if not cam:
		return
	cam.limit_left   = 0
	cam.limit_top    = 0
	cam.limit_right  = int(CAMP_W)
	cam.limit_bottom = int(CAMP_H)

func _build_background() -> void:
	var bg          := ColorRect.new()
	bg.size          = Vector2(1280, 720)
	bg.color         = Color(0.08, 0.06, 0.04)
	bg.z_index       = -10
	add_child(bg)

	# fire pits
	for pos: Vector2 in [Vector2(200, 300), Vector2(660, 280), Vector2(430, 180)]:
		var pit          := ColorRect.new()
		pit.size          = Vector2(16, 16)
		pit.position      = pos - Vector2(8, 8)
		pit.color         = Color(0.90, 0.45, 0.05)
		add_child(pit)

	# camp wall (rough line at top)
	var wall          := ColorRect.new()
	wall.size          = Vector2(860, 8)
	wall.position      = Vector2(210, 130)
	wall.color         = Color(0.28, 0.22, 0.14)
	add_child(wall)

	# south path indicator
	var path          := ColorRect.new()
	path.size          = Vector2(80, 80)
	path.position      = Vector2(390, 580)
	path.color         = Color(0.14, 0.11, 0.07)
	add_child(path)

func _build_exit_marker() -> void:
	_exit_prompt          = Label.new()
	_exit_prompt.text     = "[ F ] Volver a Valdrek" if I18nManager.get_language() == "es" else "[ F ] Return to Valdrek"
	_exit_prompt.position = Vector2(320, 610)
	_exit_prompt.visible  = false
	_exit_prompt.add_theme_font_size_override("font_size", 13)
	_exit_prompt.add_theme_color_override("font_color", Color(0.98, 0.92, 0.55))
	add_child(_exit_prompt)

func _process(_delta: float) -> void:
	_check_south_exit()

func _check_south_exit() -> void:
	if not _exit_active:
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		_exit_prompt.visible = false
		return
	var player: Node    = players[0]
	var dist:   float   = player.global_position.distance_to(EXIT_POS)
	_exit_near           = dist <= 70.0
	_exit_prompt.visible = _exit_near

func _unhandled_input(event: InputEvent) -> void:
	if _exit_near and event.is_action_pressed("interact") and not DialogueManager.is_active():
		Transition.to_scene("res://scenes/world/valdrek/valdrek.tscn")
