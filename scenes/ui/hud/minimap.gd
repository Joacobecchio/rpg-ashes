extends Control

const MAP_W    := 80
const MAP_H    := 200
const TILE_PX  := 32.0
const MINI_W   := 90.0
const MINI_H   := 225.0
const PAD      := 4.0

var _player: Node2D

func _ready() -> void:
	custom_minimum_size = Vector2(MINI_W + PAD * 2, MINI_H + PAD * 2)
	size                = Vector2(MINI_W + PAD * 2, MINI_H + PAD * 2)
	visible             = false
	call_deferred("_find_player")

func _find_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_player = players[0]

func _process(_dt: float) -> void:
	if visible and _player:
		queue_redraw()

func _draw() -> void:
	var w := MINI_W + PAD * 2
	var h := MINI_H + PAD * 2
	var off := Vector2(PAD, PAD)

	# Background + border
	draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.03, 0.03, 0.93))
	draw_rect(Rect2(1, 1, w - 2, h - 2), Color(0.4, 0.22, 0.08, 0.9), false, 1.5)

	var sx := MINI_W / MAP_W
	var sy := MINI_H / MAP_H

	# Zone fills
	_zone(off, 0,   55,  sx, sy, Color(0.20, 0.14, 0.11, 0.75))   # castle
	_zone(off, 55,  160, sx, sy, Color(0.12, 0.09, 0.07, 0.75))   # ruins
	_zone(off, 160, 200, sx, sy, Color(0.16, 0.11, 0.08, 0.75))   # village

	# Zone dividers
	draw_line(
		off + Vector2(0, 55 * sy),
		off + Vector2(MINI_W, 55 * sy),
		Color(0.3, 0.2, 0.1, 0.5), 1.0)
	draw_line(
		off + Vector2(0, 160 * sy),
		off + Vector2(MINI_W, 160 * sy),
		Color(0.3, 0.2, 0.1, 0.5), 1.0)

	# Zone labels
	var font := ThemeDB.fallback_font
	draw_string(font, off + Vector2(3, 9),        "CASTILLO",  HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.65, 0.5, 0.3))
	draw_string(font, off + Vector2(3, 55*sy+9),  "RUINAS",    HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.55, 0.45, 0.28))
	draw_string(font, off + Vector2(3, 160*sy+9), "VILLA",     HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.6, 0.48, 0.3))

	# Key points
	var north_gate_y := 2 * sy
	draw_rect(Rect2(off.x + 37*sx, off.y + north_gate_y - 1, 6*sx, 3), Color(0.9, 0.8, 0.3, 0.8))

	# Player dot
	if _player:
		var tx := _player.global_position.x / TILE_PX
		var ty := _player.global_position.y / TILE_PX
		var dot := off + Vector2(tx * sx, ty * sy)
		dot = dot.clamp(off, off + Vector2(MINI_W, MINI_H))
		draw_circle(dot, 3.5, Color(1.0, 0.88, 0.25))
		draw_circle(dot, 3.5, Color(0.0, 0.0, 0.0, 0.6), false, 1.0)

func _zone(off: Vector2, r0: int, r1: int, sx: float, sy: float, color: Color) -> void:
	draw_rect(Rect2(off.x, off.y + r0 * sy, MINI_W, (r1 - r0) * sy), color)
