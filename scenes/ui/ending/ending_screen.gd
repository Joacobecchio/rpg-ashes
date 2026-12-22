extends CanvasLayer

const QuestEndings = preload("res://scripts/systems/quest_endings.gd")

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu/main_menu.tscn"

const PANEL_W := 740.0
const PANEL_H := 470.0

const BG_COLOR       := Color(0.05, 0.03, 0.02, 0.96)
const BORDER_COLOR   := Color(0.55, 0.38, 0.08)
const BORDER_HOV     := Color(0.85, 0.65, 0.15)
const BTN_NORMAL     := Color(0.11, 0.08, 0.05)
const BTN_HOVER      := Color(0.26, 0.18, 0.08)
const COLOR_HEADER   := Color(0.68, 0.56, 0.32)
const COLOR_TITLE    := Color(0.96, 0.84, 0.50)
const COLOR_BODY     := Color(0.90, 0.86, 0.78)
const COLOR_SUBTITLE := Color(0.66, 0.60, 0.48)
const COLOR_FOOTER   := Color(0.48, 0.44, 0.36)
const TEXT_COLOR     := Color(0.95, 0.88, 0.65)

var _overlay:       ColorRect
var _panel:         Panel
var _header_lbl:    Label
var _title_lbl:     Label
var _divider:       ColorRect
var _body_lbl:      Label
var _subtitle_lbl:  Label
var _footer_lbl:    Label
var _btn_row:       HBoxContainer
var _btn_continue:  Button
var _btn_menu:      Button
var _tween:         Tween = null

func _ready() -> void:
	layer        = 22
	visible      = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()

func _build() -> void:
	_overlay = ColorRect.new()
	_overlay.color = Color(0.02, 0.01, 0.01, 0.0)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)

	_panel = Panel.new()
	_panel.size     = Vector2(PANEL_W, PANEL_H)
	_panel.position = Vector2((1280.0 - PANEL_W) * 0.5, (720.0 - PANEL_H) * 0.5)
	_panel.add_theme_stylebox_override("panel", _make_style(BG_COLOR, BORDER_COLOR))
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",   52)
	margin.add_theme_constant_override("margin_right",  52)
	margin.add_theme_constant_override("margin_top",    36)
	margin.add_theme_constant_override("margin_bottom", 34)
	_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	_header_lbl = _make_label(12, COLOR_HEADER)
	vbox.add_child(_header_lbl)

	_title_lbl = _make_label(28, COLOR_TITLE)
	vbox.add_child(_title_lbl)

	var div_wrap := CenterContainer.new()
	vbox.add_child(div_wrap)
	_divider = ColorRect.new()
	_divider.custom_minimum_size = Vector2(220.0, 1.0)
	_divider.color = BORDER_COLOR
	div_wrap.add_child(_divider)

	_body_lbl = _make_label(15, COLOR_BODY)
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.custom_minimum_size = Vector2(620.0, 128.0)
	vbox.add_child(_body_lbl)

	_subtitle_lbl = _make_label(13, COLOR_SUBTITLE)
	vbox.add_child(_subtitle_lbl)

	_footer_lbl = _make_label(12, COLOR_FOOTER)
	vbox.add_child(_footer_lbl)

	var btn_wrap := CenterContainer.new()
	vbox.add_child(btn_wrap)

	_btn_row = HBoxContainer.new()
	_btn_row.add_theme_constant_override("separation", 24)
	btn_wrap.add_child(_btn_row)

	_btn_continue = _make_btn(_on_continue)
	_btn_menu     = _make_btn(_on_back_to_menu)
	_btn_row.add_child(_btn_continue)
	_btn_row.add_child(_btn_menu)

# ── API pública ───────────────────────────────────────────────────────────────

func show_ending(path_id: String) -> void:
	var data: Dictionary = QuestEndings.get_ending(path_id, I18nManager.get_language())
	_header_lbl.text   = data["header"]
	_title_lbl.text    = data["title"]
	_body_lbl.text     = data["body"]
	_subtitle_lbl.text = data["subtitle"]
	_footer_lbl.text   = data["footer"]
	_btn_continue.text = data["btn_continue"]
	_btn_menu.text     = data["btn_menu"]

	# Deshabilitar botones hasta que termine el fade del texto para evitar
	# cerrar el epílogo con un clic/tecla residual del diálogo anterior.
	_btn_continue.disabled = true
	_btn_menu.disabled     = true

	_overlay.color.a        = 0.0
	_panel.modulate.a       = 0.0
	_body_lbl.modulate.a    = 0.0
	_subtitle_lbl.modulate.a = 0.0
	_footer_lbl.modulate.a  = 0.0
	_btn_row.modulate.a     = 0.0

	visible = true
	AudioManager.play_sfx("ending", 0.0)

	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(_overlay, "color:a", 0.90, 0.60)
	_tween.parallel().tween_property(_panel, "modulate:a", 1.0, 0.55).set_delay(0.15)
	_tween.tween_property(_body_lbl, "modulate:a", 1.0, 0.55)
	_tween.parallel().tween_property(_subtitle_lbl, "modulate:a", 1.0, 0.50).set_delay(0.20)
	_tween.parallel().tween_property(_footer_lbl, "modulate:a", 1.0, 0.45).set_delay(0.35)
	_tween.tween_property(_btn_row, "modulate:a", 1.0, 0.40)
	_tween.tween_callback(_enable_buttons)

func _enable_buttons() -> void:
	_btn_continue.disabled = false
	_btn_menu.disabled     = false

# ── Callbacks ─────────────────────────────────────────────────────────────────

func _save_current_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		SaveSystem.save(players[0])

func _on_continue() -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	_save_current_player()
	visible = false
	GameManager.close_quest_ending()

func _on_back_to_menu() -> void:
	AudioManager.play_sfx("ui_click", 0.03)
	_save_current_player()
	visible = false
	GameManager.close_quest_ending()
	Transition.to_scene(MAIN_MENU_SCENE)

# ── Helpers UI ────────────────────────────────────────────────────────────────

func _make_label(font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _make_btn(cb: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(220.0, 44.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", TEXT_COLOR)
	btn.add_theme_stylebox_override("normal",   _make_style(BTN_NORMAL, BORDER_COLOR))
	btn.add_theme_stylebox_override("hover",    _make_style(BTN_HOVER,  BORDER_HOV))
	btn.add_theme_stylebox_override("pressed",  _make_style(BTN_HOVER,  BORDER_HOV))
	btn.add_theme_stylebox_override("disabled", _make_style(BTN_NORMAL, BORDER_COLOR))
	btn.add_theme_stylebox_override("focus",    StyleBoxEmpty.new())
	btn.pressed.connect(cb)
	return btn

func _make_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color            = bg
	sb.border_color        = border
	sb.border_width_left   = 1
	sb.border_width_right  = 1
	sb.border_width_top    = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left     = 4
	sb.corner_radius_top_right    = 4
	sb.corner_radius_bottom_left  = 4
	sb.corner_radius_bottom_right = 4
	return sb
