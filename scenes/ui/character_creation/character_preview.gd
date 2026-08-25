extends Control

# Dibuja la figura del personaje sobre el escenario: resplandor cálido detrás,
# sombra elíptica a los pies y la composición cuerpo+cabeza que resuelve
# CharacterAppearance. No decide QUÉ personaje mostrar: solo lo muestra.
#
# Si la combinación no tiene arte muestra un placeholder explícito. Nunca cae al
# humano por defecto: preferimos un marco vacío honesto a una figura que miente.

const Appearance  = preload("res://scripts/systems/character_appearance.gd")
const UiGradients = preload("res://scripts/systems/ui_gradients.gd")

# ── Medidas ───────────────────────────────────────────────────────────────────

# Alto objetivo de la figura. El personaje es el centro de la pantalla.
const FIGURE_HEIGHT: float = 470.0

# Separación entre el borde inferior del control y los pies.
const FEET_MARGIN: float = 6.0

const GLOW_SIZE:      Vector2 = Vector2(640, 640)
const GLOW_COLOR:     Color   = Color(1.00, 0.58, 0.24, 0.42)
const GLOW_CORE:      float   = 0.10
const GLOW_Y_RATIO:   float   = 0.46  # centro del resplandor, en fracción del alto de la figura

const SHADOW_SIZE:    Vector2 = Vector2(320, 74)
const SHADOW_COLOR:   Color   = Color(0.02, 0.01, 0.01, 0.72)
const SHADOW_Y_LIFT:  float   = 10.0  # cuánto sube la sombra respecto de la línea de pies
const SHADOW_CORE:    float   = 0.20  # núcleo sólido antes de empezar a difuminar

const GRADIENT_STEPS: int = 64

# ── Placeholder ───────────────────────────────────────────────────────────────

const PLACEHOLDER_SIZE:   Vector2 = Vector2(210, 430)
const PLACEHOLDER_BORDER: Color   = Color(0.52, 0.42, 0.26, 0.75)
const PLACEHOLDER_FILL:   Color   = Color(0.06, 0.05, 0.04, 0.45)
const PLACEHOLDER_TEXT:   Color   = Color(0.72, 0.64, 0.48)
const PLACEHOLDER_BORDER_W: int   = 2

# ── Nodos ─────────────────────────────────────────────────────────────────────

var _glow:        TextureRect
var _shadow:      TextureRect
var _body:        TextureRect
var _head:        TextureRect
var _placeholder: Panel
var _placeholder_label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()

func _build() -> void:
	_glow = _make_radial(GLOW_COLOR, GLOW_CORE)
	add_child(_glow)

	_shadow = _make_radial(SHADOW_COLOR, SHADOW_CORE)
	add_child(_shadow)

	# El orden entre cabeza y cuerpo NO es fijo: depende del ángulo, y lo decide
	# CharacterAppearance.head_behind(). Se reordena en cada show_figure().
	_body = _make_layer()
	_head = _make_layer()
	add_child(_body)
	add_child(_head)

	_placeholder = Panel.new()
	_placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color            = PLACEHOLDER_FILL
	style.border_color        = PLACEHOLDER_BORDER
	style.border_width_left   = PLACEHOLDER_BORDER_W
	style.border_width_right  = PLACEHOLDER_BORDER_W
	style.border_width_top    = PLACEHOLDER_BORDER_W
	style.border_width_bottom = PLACEHOLDER_BORDER_W
	_placeholder.add_theme_stylebox_override("panel", style)
	_placeholder.visible = false
	add_child(_placeholder)

	_placeholder_label = Label.new()
	_placeholder_label.mouse_filter          = Control.MOUSE_FILTER_IGNORE
	_placeholder_label.horizontal_alignment  = HORIZONTAL_ALIGNMENT_CENTER
	_placeholder_label.vertical_alignment    = VERTICAL_ALIGNMENT_CENTER
	_placeholder_label.autowrap_mode         = TextServer.AUTOWRAP_WORD_SMART
	_placeholder_label.add_theme_color_override("font_color", PLACEHOLDER_TEXT)
	_placeholder_label.visible = false
	add_child(_placeholder_label)

func _make_layer() -> TextureRect:
	var rect := TextureRect.new()
	rect.mouse_filter  = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode   = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode  = TextureRect.STRETCH_SCALE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return rect

# Degradado radial: opaco en el centro, transparente en el borde.
func _make_radial(color: Color, core: float = 0.0) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture      = UiGradients.radial_fade(color, core, GRADIENT_STEPS)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	return rect

# ── API ───────────────────────────────────────────────────────────────────────

# `missing_text` es lo que se muestra cuando no hay arte; lo provee la pantalla
# porque el texto vive en el catálogo de idioma, no acá.
func show_figure(race: String, gender: String, head: String, angle: String, missing_text: String) -> void:
	var figure: Dictionary = Appearance.get_figure(race, gender, head, angle)
	var center_x: float = size.x * 0.5
	var feet_y: float   = size.y - FEET_MARGIN

	if figure["size"] == Vector2.ZERO:
		_set_figure_visible(false)
		_show_placeholder(missing_text, center_x, feet_y)
		return

	_placeholder.visible       = false
	_placeholder_label.visible = false
	_set_figure_visible(true)

	var art_size: Vector2 = figure["size"]
	var scale_f: float    = FIGURE_HEIGHT / art_size.y
	var draw_size: Vector2 = art_size * scale_f
	var origin := Vector2(center_x - draw_size.x * 0.5, feet_y - draw_size.y)

	_place(_body, figure["body_tex"], figure["body_rect"], origin, scale_f)
	_place(_head, figure["head_tex"], figure["head_rect"], origin, scale_f)
	_apply_head_order(angle)

	_glow.size     = GLOW_SIZE
	_glow.position = Vector2(center_x, feet_y - FIGURE_HEIGHT * GLOW_Y_RATIO) - GLOW_SIZE * 0.5

	_shadow.size     = SHADOW_SIZE
	_shadow.position = Vector2(center_x, feet_y - SHADOW_Y_LIFT) - SHADOW_SIZE * 0.5

# El último hijo se dibuja arriba: de espalda la cabeza va debajo del cuerpo,
# en el resto de los ángulos va encima.
func _apply_head_order(angle: String) -> void:
	if Appearance.head_behind(angle):
		move_child(_head, _body.get_index())
	else:
		move_child(_head, _body.get_index() + 1)

func _place(layer: TextureRect, tex: Texture2D, rect: Rect2, origin: Vector2, scale_f: float) -> void:
	layer.texture = tex
	layer.visible = tex != null
	if tex == null:
		return
	layer.position = origin + rect.position * scale_f
	layer.size     = rect.size * scale_f

func _set_figure_visible(on: bool) -> void:
	_body.visible   = on
	_head.visible   = on and _head.texture != null
	_glow.visible   = on
	_shadow.visible = on

func _show_placeholder(text: String, center_x: float, feet_y: float) -> void:
	var rect := Rect2(
		Vector2(center_x - PLACEHOLDER_SIZE.x * 0.5, feet_y - PLACEHOLDER_SIZE.y),
		PLACEHOLDER_SIZE)
	_placeholder.position = rect.position
	_placeholder.size     = rect.size
	_placeholder.visible  = true

	_placeholder_label.position = rect.position
	_placeholder_label.size     = rect.size
	_placeholder_label.text     = text
	_placeholder_label.visible  = true
