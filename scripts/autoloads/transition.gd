extends CanvasLayer

var _overlay: ColorRect

func _ready() -> void:
	layer = 100
	_overlay = ColorRect.new()
	_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_fade_in()

func _fade_in() -> void:
	var tween := create_tween()
	tween.tween_property(_overlay, "color:a", 0.0, 0.45)

func to_scene(path: String) -> void:
	DialogueManager.force_close()
	_overlay.color = Color(0.0, 0.0, 0.0, _overlay.color.a)
	var tween := create_tween()
	tween.tween_property(_overlay, "color:a", 1.0, 0.35)
	tween.tween_callback(func(): get_tree().change_scene_to_file(path))
	tween.tween_interval(0.08)
	tween.tween_property(_overlay, "color:a", 0.0, 0.45)

# Feedback visual breve para muerte y respawn sin cambiar de escena ni cerrar diálogos ajenos.
func flash_respawn(on_midpoint: Callable, on_finished: Callable = Callable()) -> void:
	_overlay.color = Color(0.16, 0.02, 0.02, 0.0)
	var tween := create_tween()
	tween.tween_property(_overlay, "color:a", 0.92, 0.28)
	tween.tween_callback(func():
		if on_midpoint.is_valid():
			on_midpoint.call()
	)
	tween.tween_interval(0.12)
	tween.tween_property(_overlay, "color:a", 0.0, 0.35)
	tween.tween_callback(func():
		_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
		if on_finished.is_valid():
			on_finished.call()
	)
