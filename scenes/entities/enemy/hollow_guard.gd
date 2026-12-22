extends "res://scenes/entities/enemy/enemy.gd"

func _ready() -> void:
	if DialogueManager.get_flag("varek_dead"):
		set_physics_process(false)
		visible = false
		queue_free()
		return
	hp        = 100
	max_hp    = 100
	atk       = 12
	xp_reward = 30
	super._ready()
	state = State.GUARD
	add_to_group("varek_guard")

func _build_visuals() -> void:
	_body_rect          = ColorRect.new()
	_body_rect.size     = Vector2(26, 32)
	_body_rect.position = Vector2(-13, -16)
	_body_rect.color    = Color(0.38, 0.40, 0.44)
	add_child(_body_rect)

	var badge          := ColorRect.new()
	badge.size          = Vector2(8, 8)
	badge.position      = Vector2(-4, -8)
	badge.color         = Color(0.62, 0.62, 0.68)
	add_child(badge)

	var bar_bg         := ColorRect.new()
	bar_bg.size         = Vector2(BAR_WIDTH, BAR_HEIGHT)
	bar_bg.position     = Vector2(-BAR_WIDTH * 0.5, -26.0)
	bar_bg.color        = Color(0.10, 0.10, 0.15)
	add_child(bar_bg)

	_hp_bar_fill          = ColorRect.new()
	_hp_bar_fill.size     = Vector2(BAR_WIDTH, BAR_HEIGHT)
	_hp_bar_fill.position = Vector2(-BAR_WIDTH * 0.5, -26.0)
	_hp_bar_fill.color    = Color(0.45, 0.47, 0.52)
	add_child(_hp_bar_fill)

func _flash_hit() -> void:
	var tween := create_tween()
	tween.tween_property(_body_rect, "color", Color.WHITE, 0.05)
	tween.tween_property(_body_rect, "color", Color(0.38, 0.40, 0.44), 0.12)

func _try_drop() -> void:
	pass
