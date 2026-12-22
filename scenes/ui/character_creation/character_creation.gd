extends Control

# Pantalla de creación de personaje — composición "Opción A".
#
# El fondo del juego ES el escenario: no hay recuadros ornamentados. El personaje
# se para en el centro y la información se acomoda en dos columnas de pantalla.
# Consecuencia: los labels (NOMBRE/RAZA/…, HP/MP/…, títulos de sección) ya no
# vienen horneados dentro de los PNG, se dibujan como texto. Eso es lo que
# destraba la traducción — "CLASE" estaba pintada dentro de la imagen — y mata
# la clase de bug de tener texto duplicado a mano contra texto pintado.

const Preview     = preload("res://scenes/ui/character_creation/character_preview.gd")
const Appearance  = preload("res://scripts/systems/character_appearance.gd")
const UiGradients = preload("res://scripts/systems/ui_gradients.gd")
const Sheet       = preload("res://scripts/systems/character_sheet.gd")
const Names       = preload("res://scripts/systems/character_names.gd")

# ── Opciones ──────────────────────────────────────────────────────────────────

const RACES: Array[String]        = ["human", "elf", "dwarf", "orc", "draconic", "gnome"]
const CLASSES: Array[String]      = ["warrior", "paladin", "berserker", "ranger", "assassin", "pyromancer", "necromancer", "inquisitor", "warlock"]
const FACTIONS: Array[String]     = ["ashen_order", "black_choir", "hollow_pact", "iron_wolves", "emberborn", "ashen_veil", "frostborn_clans"]
const GENDERS: Array[String]      = ["male", "female"]

# ── Layout ────────────────────────────────────────────────────────────────────
# Ya no hay recuadros a los que anclarse: el posicionamiento es por columnas de
# pantalla. Los helpers de fracciones siguen para lo que sí depende de arte.

const SCREEN_SIZE: Vector2 = Vector2(1280, 720)

const COL_TOP:      float = 112.0
const COL_WIDTH:    float = 300.0
const LEFT_COL_X:   float = 44.0
const RIGHT_COL_X:  float = 936.0  # 1280 - 44 - COL_WIDTH

# Columna izquierda
const NAME_LABEL_H:  float = 17.0
const NAME_FIELD_H:  float = 32.0
const NAME_GAP:      float = 14.0
const SEL_ROW_H:     float = 62.0
const SEL_LABEL_W:   float = 84.0
const SEL_ARROW_W:   float = 26.0
const SEL_ARROW_H:   float = 18.0
const SEL_ROW_PAD:   float = 6.0

# Columna derecha
const SECTION_H:     float = 22.0
const SECTION_GAP:   float = 8.0
const STAT_ROW_H:    float = 34.0
const STAT_LABEL_W:  float = 44.0
const STAT_VALUE_W:  float = 46.0
const STAT_GAP:      float = 8.0
const STAT_BAR_H:    float = 8.0
const BLOCK_GAP:     float = 26.0
const BONUS_ROW_H:   float = 32.0
const BONUS_LABEL_W: float = 92.0
const BONUS_GAP:     float = 8.0

# Zona del personaje. Los pies quedan a FEET del borde inferior del control.
const PREVIEW_BOX: Rect2 = Rect2(340, 186, 600, 510)

# Flechas de rotación, a los costados de la figura.
const ROT_ARROW_SIZE: Vector2 = Vector2(94, 47)
const ROT_ARROW_Y:    float   = 404.0
const ROT_ARROW_LEFT_X:  float = 414.0
const ROT_ARROW_RIGHT_X: float = 772.0

# Título y botones: se quedan donde estaban.
const TITLE_SIZE: Vector2 = Vector2(536, 357)
const TITLE_POS:  Vector2 = Vector2(372, -118)
const BACK_SIZE:  Vector2 = Vector2(264, 91)
const BACK_POS:   Vector2 = Vector2(18, 12)
const START_SIZE: Vector2 = Vector2(264, 176)
const START_POS:  Vector2 = Vector2(970, 544)

# ── Tipografía ────────────────────────────────────────────────────────────────
# El proyecto no tiene fuentes propias (no hay .ttf/.otf en assets/): todo cae en
# la default de Godot, que es una sans y desentona con el arte. Está centralizado
# acá a propósito: el día que entre una fuente, se cambia en _font() y nada más.

const FONT_SECTION:     int = 15
const FONT_ROW_LABEL:   int = 11
const FONT_NAME:        int = 14
const FONT_STAT_VALUE:  int = 12
const FONT_SEL_RANGE:   Vector2i = Vector2i(10, 14)
const FONT_BONUS_LABEL_RANGE: Vector2i = Vector2i(9, 12)
const FONT_BONUS_VALUE_RANGE: Vector2i = Vector2i(9, 13)

# Tracking (separación entre glifos) para emular versalita con la fuente default.
const TRACK_SECTION: int = 3
const TRACK_LABEL:   int = 1

# ── Paleta ────────────────────────────────────────────────────────────────────

const COLOR_SECTION:   Color = Color(0.88, 0.74, 0.44)
const COLOR_LABEL:     Color = Color(0.60, 0.53, 0.40)
const COLOR_VALUE:     Color = Color(0.95, 0.88, 0.65)
const COLOR_SEPARATOR: Color = Color(0.46, 0.37, 0.22, 0.45)
const BONUS_LABEL_COLOR: Color = Color(0.62, 0.55, 0.40)
const BONUS_VALUE_COLOR: Color = Color(0.92, 0.86, 0.66)
const COLOR_BAR_BG:    Color = Color(0.08, 0.06, 0.04, 0.85)
const COLOR_NAME_BG:   Color = Color(0.09, 0.07, 0.05, 0.72)
const COLOR_NAME_LINE: Color = Color(0.46, 0.32, 0.14, 0.85)

const SEPARATOR_H: float = 1.0
const ARROW_HOVER: Color = Color(1.20, 1.08, 0.85)
const BTN_HOVER:   Color = Color(1.15, 1.05, 0.85)
const ARROW_OFF:   Color = Color(1.0, 1.0, 1.0, 0.22)

# Viñeta: el fondo tiene el centro muy claro y se come al personaje.
const VIGNETTE_INNER: Color = Color(0.0, 0.0, 0.0, 0.0)
const VIGNETTE_OUTER: Color = Color(0.02, 0.01, 0.01, 0.80)
const VIGNETTE_CORE:  float = 0.42  # el centro queda limpio; recién ahí arranca a cerrar

const STAT_COLORS: Dictionary = {
	"hp":  Color(0.80, 0.12, 0.12),
	"mp":  Color(0.15, 0.40, 0.90),
	"atk": Color(0.90, 0.55, 0.10),
	"dex": Color(0.20, 0.75, 0.30),
	"mag": Color(0.60, 0.20, 0.90),
	"vit": Color(0.85, 0.78, 0.20),
}

# Techos de referencia para las barras (no es balance: solo escala visual).
const STAT_BAR_MAX: Dictionary = {
	"hp": 1500, "mp": 900, "atk": 30, "dex": 30, "mag": 30, "vit": 25,
}

# Filas de selector de la columna izquierda, en orden.
const SEL_KEYS: Array[String] = ["race", "class", "faction", "gender", "head"]

# ── Assets ────────────────────────────────────────────────────────────────────

const BG_PATH:          String = "res://assets/images/ui/character-creation/background.png"
const ARROW_LEFT_PATH:  String = "res://assets/images/ui/character-creation/buttons/arrows/arrow-left.png"
const ARROW_RIGHT_PATH: String = "res://assets/images/ui/character-creation/buttons/arrows/arrow-right.png"
const ROT_LEFT_PATH:    String = "res://assets/images/ui/character-creation/buttons/arrows/arrows-preview-left.png"
const ROT_RIGHT_PATH:   String = "res://assets/images/ui/character-creation/buttons/arrows/arrows-preview-right.png"

const TITLE_ES: String = "res://assets/images/ui/character-creation/title/es/crea-tu-personaje.png"
const TITLE_EN: String = "res://assets/images/ui/character-creation/title/en/create-your-character.png"
const BACK_ES:  String = "res://assets/images/ui/character-creation/buttons/es/volver.png"
const BACK_EN:  String = "res://assets/images/ui/character-creation/buttons/en/back.png"
const START_ES: String = "res://assets/images/ui/character-creation/buttons/es/comenzar.png"
const START_EN: String = "res://assets/images/ui/character-creation/buttons/en/start-game.png"

# ── Ceniza ────────────────────────────────────────────────────────────────────

const ASH_COUNT:      int   = 45
const ASH_FALL_Y:     float = 735.0
const ASH_SPAWN_SPAN: float = 755.0

# ── Escenas ───────────────────────────────────────────────────────────────────

const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu/main_menu.tscn"
const NEW_GAME_SCENE:  String = "res://scenes/world/valdrek/valdrek.tscn"

# ── Estado ────────────────────────────────────────────────────────────────────

var race_idx:    int = 0
var class_idx:   int = 0
var faction_idx: int = 0
var gender_idx:  int = 0
var head_idx:    int = 0
var angle_idx:   int = 0

var _name_input:   LineEdit
var _preview:      Control
var _stat_bars:    Dictionary = {}
var _stat_labels:  Dictionary = {}
var _sel_labels:   Dictionary = {}
var _sel_arrows:   Dictionary = {}
var _bonus_values: Dictionary = {}
var _rot_arrows:   Array[TextureButton] = []

# Ancho completo de la barra de atributos (se calcula al construir el panel).
var _bar_full_w: float = 0.0

# ── Idioma y textos ───────────────────────────────────────────────────────────

func _lang() -> String:
	return I18nManager.get_language()

func _ui(es_path: String, en_path: String) -> Texture2D:
	return load(en_path if _lang() == "en" else es_path)

# ── Build ─────────────────────────────────────────────────────────────────────

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh()

func _build_ui() -> void:
	_build_backdrop()

	var title := TextureRect.new()
	title.texture      = _ui(TITLE_ES, TITLE_EN)
	title.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_SCALE
	title.size         = TITLE_SIZE
	title.position     = TITLE_POS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	_build_preview()
	_build_left_column()
	_build_right_column()

	add_child(_make_img_btn(BACK_ES, BACK_EN, BACK_SIZE, BACK_POS, _on_back))
	add_child(_make_img_btn(START_ES, START_EN, START_SIZE, START_POS, _on_start))

func _build_backdrop() -> void:
	var bg := TextureRect.new()
	bg.texture      = load(BG_PATH)
	bg.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size         = SCREEN_SIZE
	bg.position     = Vector2.ZERO
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Viñeta: oscurece los bordes para que el centro (y el personaje) respire.
	var vignette := TextureRect.new()
	vignette.texture      = UiGradients.radial(VIGNETTE_INNER, VIGNETTE_OUTER, VIGNETTE_CORE)
	vignette.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.size         = SCREEN_SIZE
	vignette.position     = Vector2.ZERO
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)

	_spawn_ash()

# ── Vista previa ──────────────────────────────────────────────────────────────

func _build_preview() -> void:
	_preview = Preview.new()
	_preview.position = PREVIEW_BOX.position
	_preview.size     = PREVIEW_BOX.size
	add_child(_preview)

	_rot_arrows.clear()
	_rot_arrows.append(_make_arrow_btn(ROT_LEFT_PATH,
		Rect2(Vector2(ROT_ARROW_LEFT_X, ROT_ARROW_Y), ROT_ARROW_SIZE),
		func() -> void: _rotate(-1)))
	_rot_arrows.append(_make_arrow_btn(ROT_RIGHT_PATH,
		Rect2(Vector2(ROT_ARROW_RIGHT_X, ROT_ARROW_Y), ROT_ARROW_SIZE),
		func() -> void: _rotate(1)))
	for arrow in _rot_arrows:
		add_child(arrow)

# ── Columna izquierda ─────────────────────────────────────────────────────────

func _build_left_column() -> void:
	var y: float = COL_TOP

	add_child(_make_label(Rect2(LEFT_COL_X, y, COL_WIDTH, NAME_LABEL_H),
		_upper(Names.label("name", _lang())), FONT_ROW_LABEL, COLOR_LABEL, TRACK_LABEL))
	y += NAME_LABEL_H

	_name_input = LineEdit.new()
	_name_input.placeholder_text    = Names.ui("name_placeholder", _lang())
	_name_input.position            = Vector2(LEFT_COL_X, y)
	_name_input.size                = Vector2(COL_WIDTH, NAME_FIELD_H)
	_name_input.custom_minimum_size = _name_input.size
	_name_input.add_theme_font_override("font", _font())
	_name_input.add_theme_font_size_override("font_size", FONT_NAME)
	_name_input.add_theme_color_override("font_color", COLOR_VALUE)
	var style := StyleBoxFlat.new()
	style.bg_color            = COLOR_NAME_BG
	style.border_color        = COLOR_NAME_LINE
	style.border_width_bottom = 1
	_name_input.add_theme_stylebox_override("normal", style)
	_name_input.add_theme_stylebox_override("focus", style)
	add_child(_name_input)
	y += NAME_FIELD_H + NAME_GAP

	# El tamaño del valor se calcula una sola vez contra el peor caso posible,
	# así ninguna combinación desborda ni la tipografía salta al mover flechas.
	var value_w: float  = COL_WIDTH - SEL_LABEL_W - SEL_ARROW_W * 2.0 - SEL_ROW_PAD * 2.0
	var value_font: int = _fit_font(Names.selector_samples(_lang()), value_w, FONT_SEL_RANGE)

	for key in SEL_KEYS:
		_build_selector_row(key, y, value_font)
		y += SEL_ROW_H

func _build_selector_row(key: String, top: float, value_font: int) -> void:
	add_child(_make_label(Rect2(LEFT_COL_X, top, SEL_LABEL_W, SEL_ROW_H),
		_upper(Names.label(key, _lang())), FONT_ROW_LABEL, COLOR_LABEL, TRACK_LABEL))

	var x0: float = LEFT_COL_X + SEL_LABEL_W + SEL_ROW_PAD
	var x1: float = LEFT_COL_X + COL_WIDTH - SEL_ROW_PAD
	var arrow_y: float = top + (SEL_ROW_H - SEL_ARROW_H) * 0.5

	# El sprite de flecha es finito pero el área clickeable ocupa la fila entera.
	var left_btn: TextureButton = _make_arrow_btn(ARROW_LEFT_PATH,
		Rect2(x0, arrow_y, SEL_ARROW_W, SEL_ARROW_H),
		func() -> void: _change(key, -1))
	var right_btn: TextureButton = _make_arrow_btn(ARROW_RIGHT_PATH,
		Rect2(x1 - SEL_ARROW_W, arrow_y, SEL_ARROW_W, SEL_ARROW_H),
		func() -> void: _change(key, 1))
	add_child(left_btn)
	add_child(right_btn)
	_sel_arrows[key] = [left_btn, right_btn]

	var value := _make_label(
		Rect2(x0 + SEL_ARROW_W, top, x1 - x0 - SEL_ARROW_W * 2.0, SEL_ROW_H),
		"", value_font, COLOR_VALUE)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sel_labels[key] = value
	add_child(value)

	add_child(_make_separator(Rect2(LEFT_COL_X, top + SEL_ROW_H - SEPARATOR_H,
		COL_WIDTH, SEPARATOR_H)))

# ── Columna derecha ───────────────────────────────────────────────────────────

func _build_right_column() -> void:
	var y: float = COL_TOP
	y = _build_section_title("attributes", y)
	y = _build_attr_rows(y)
	y += BLOCK_GAP
	y = _build_section_title("bonuses", y)
	_build_bonus_rows(y)

func _build_section_title(key: String, top: float) -> float:
	add_child(_make_label(Rect2(RIGHT_COL_X, top, COL_WIDTH, SECTION_H),
		_upper(Names.label(key, _lang())), FONT_SECTION, COLOR_SECTION, TRACK_SECTION))
	add_child(_make_separator(Rect2(RIGHT_COL_X, top + SECTION_H, COL_WIDTH, SEPARATOR_H)))
	return top + SECTION_H + SECTION_GAP

func _build_attr_rows(top: float) -> float:
	var bar_x: float = RIGHT_COL_X + STAT_LABEL_W + STAT_VALUE_W + STAT_GAP
	_bar_full_w = RIGHT_COL_X + COL_WIDTH - bar_x

	var y: float = top
	for key in Sheet.STAT_KEYS:
		add_child(_make_label(Rect2(RIGHT_COL_X, y, STAT_LABEL_W, STAT_ROW_H),
			Names.stat(key, _lang()), FONT_ROW_LABEL, COLOR_LABEL, TRACK_LABEL))

		var value := _make_label(Rect2(RIGHT_COL_X + STAT_LABEL_W, y, STAT_VALUE_W, STAT_ROW_H),
			"", FONT_STAT_VALUE, COLOR_VALUE)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_stat_labels[key] = value
		add_child(value)

		var bar_pos := Vector2(bar_x, y + (STAT_ROW_H - STAT_BAR_H) * 0.5)

		var bar_bg := ColorRect.new()
		bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_bg.position     = bar_pos
		bar_bg.size         = Vector2(_bar_full_w, STAT_BAR_H)
		bar_bg.color        = COLOR_BAR_BG
		add_child(bar_bg)

		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.position     = bar_pos
		bar.size         = Vector2(_bar_full_w, STAT_BAR_H)
		bar.color        = STAT_COLORS.get(key, COLOR_VALUE)
		_stat_bars[key] = bar
		add_child(bar)

		y += STAT_ROW_H
	return y

func _build_bonus_rows(top: float) -> void:
	var value_w: float  = COL_WIDTH - BONUS_LABEL_W - BONUS_GAP
	var label_font: int = _fit_font(Sheet.label_samples(_lang()), BONUS_LABEL_W, FONT_BONUS_LABEL_RANGE)
	var value_font: int = _fit_font(Sheet.value_samples(CLASSES, FACTIONS, _lang()), value_w, FONT_BONUS_VALUE_RANGE)

	var y: float = top
	for key in Sheet.BONUS_ROWS:
		add_child(_make_label(Rect2(RIGHT_COL_X, y, BONUS_LABEL_W, BONUS_ROW_H),
			Sheet.label(key, _lang()), label_font, BONUS_LABEL_COLOR))

		var value := _make_label(
			Rect2(RIGHT_COL_X + BONUS_LABEL_W + BONUS_GAP, y, value_w, BONUS_ROW_H),
			"", value_font, BONUS_VALUE_COLOR)
		_bonus_values[key] = value
		add_child(value)

		y += BONUS_ROW_H

# ── Lógica de selección ───────────────────────────────────────────────────────

func _change(key: String, delta: int) -> void:
	match key:
		"race":    race_idx    = wrapi(race_idx    + delta, 0, RACES.size())
		"class":   class_idx   = wrapi(class_idx   + delta, 0, CLASSES.size())
		"faction": faction_idx = wrapi(faction_idx + delta, 0, FACTIONS.size())
		"gender":  gender_idx  = wrapi(gender_idx  + delta, 0, GENDERS.size())
		"head":    head_idx    = _wrap_head(delta)
	_refresh()

func _rotate(delta: int) -> void:
	angle_idx = Appearance.next_angle(angle_idx, delta)
	_refresh()

func _wrap_head(delta: int) -> int:
	var heads: Array[String] = _available_heads()
	if heads.size() <= 1:
		return 0
	return wrapi(head_idx + delta, 0, heads.size())

func _available_heads() -> Array[String]:
	return Appearance.heads_for(RACES[race_idx], GENDERS[gender_idx])

func _current_head() -> String:
	var heads: Array[String] = _available_heads()
	if heads.is_empty():
		return ""
	return heads[clampi(head_idx, 0, heads.size() - 1)]

func _refresh() -> void:
	# Cambiar raza o género cambia qué cabezas existen: el índice se reencuadra.
	var heads: Array[String] = _available_heads()
	head_idx = clampi(head_idx, 0, maxi(0, heads.size() - 1))

	_sel_labels["race"].text    = Names.race(RACES[race_idx], _lang())
	_sel_labels["class"].text   = Names.char_class(CLASSES[class_idx], _lang())
	_sel_labels["faction"].text = Names.faction(FACTIONS[faction_idx])
	_sel_labels["gender"].text  = Names.gender(GENDERS[gender_idx], _lang())
	if heads.is_empty():
		_sel_labels["head"].text = Sheet.empty_text(_lang())
	else:
		_sel_labels["head"].text = Names.head(_current_head(), _lang())

	# Una sola cabeza (o ninguna) no se puede recorrer: la fila se muestra igual
	# pero sin flechas activas.
	_set_arrows_enabled("head", heads.size() > 1)

	var has_art: bool = Appearance.has_art(RACES[race_idx], GENDERS[gender_idx])
	for arrow in _rot_arrows:
		arrow.disabled = not has_art
		arrow.modulate = Color.WHITE if has_art else ARROW_OFF

	_preview.call("show_figure", RACES[race_idx], GENDERS[gender_idx], _current_head(),
		Appearance.ANGLES[angle_idx], Names.ui("no_preview", _lang()))

	var stats: Dictionary = StatsSystem.create_character(
		RACES[race_idx], CLASSES[class_idx], FACTIONS[faction_idx])
	for key in Sheet.STAT_KEYS:
		var val: int = int(stats.get(key, 0))
		if key == "hp":
			val = int(stats.get("max_hp", 0))
		elif key == "mp":
			val = int(stats.get("max_mp", 0))
		var pct: float = clampf(float(val) / float(STAT_BAR_MAX.get(key, 100)), 0.0, 1.0)
		_stat_bars[key].size.x = _bar_full_w * pct
		_stat_labels[key].text = str(val)

	_refresh_bonus_rows()

func _set_arrows_enabled(key: String, enabled: bool) -> void:
	for btn in _sel_arrows.get(key, []):
		var arrow: TextureButton = btn
		arrow.disabled = not enabled
		arrow.modulate = Color.WHITE if enabled else ARROW_OFF

func _refresh_bonus_rows() -> void:
	var char_class: String = CLASSES[class_idx]
	var faction: String    = FACTIONS[faction_idx]

	var values: Dictionary = Sheet.bonus_values(char_class, faction, _lang())
	for key in values:
		_bonus_values[key].text = String(values[key])

	# La matriz de compatibilidad estaba diseñada y sin usar: esta es la única
	# superficie donde el jugador ve si su combinación tiene sentido en el mundo.
	var compat_lbl: Label = _bonus_values["compat"]
	compat_lbl.text = Sheet.compat_text(char_class, faction, _lang())
	compat_lbl.add_theme_color_override("font_color",
		Sheet.COMPAT_COLORS[Sheet.compat_index(char_class, faction)])

# ── Ajuste de tipografía ──────────────────────────────────────────────────────

# Mayor tamaño del rango con el que TODAS las muestras entran en max_w.
func _fit_font(samples: Array[String], max_w: float, limits: Vector2i) -> int:
	var font: Font = _font()
	var size: int  = limits.y
	while size > limits.x:
		var fits: bool = true
		for s in samples:
			if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
				fits = false
				break
		if fits:
			break
		size -= 1
	return size

# ── Acciones ──────────────────────────────────────────────────────────────────

func _on_back() -> void:
	Transition.to_scene(MAIN_MENU_SCENE)

func _on_start() -> void:
	var char_name: String = _name_input.text.strip_edges()
	if char_name.is_empty():
		char_name = Names.race(RACES[race_idx], _lang())
	GameManager.set_player_data({
		"name":       char_name,
		"race":       RACES[race_idx],
		"char_class": CLASSES[class_idx],
		"faction":    FACTIONS[faction_idx],
		"gender":     GENDERS[gender_idx],
	})
	_start_new_run()
	Transition.to_scene(NEW_GAME_SCENE)

# Punto de no retorno de la partida nueva: recién acá se descarta el estado
# anterior. Antes de este punto el jugador todavía puede volver al menú sin
# perder su partida guardada.
func _start_new_run() -> void:
	DialogueManager.reset()
	InventorySystem.reset()
	SaveSystem.delete_save()
	GameManager.clear_runtime_stats()
	# El jugador debe usar los datos recién creados, no un save previo:
	# se marca el save como ya aplicado para que player.gd no lo lea.
	GameManager.save_applied = true

# ── Helpers UI ────────────────────────────────────────────────────────────────

# Punto único de tipografía: el proyecto no tiene fuente propia todavía.
func _font(tracking: int = 0) -> Font:
	var base: Font = get_theme_default_font()
	if tracking == 0:
		return base
	var variation := FontVariation.new()
	variation.base_font      = base
	variation.spacing_glyph  = tracking
	return variation

func _upper(text: String) -> String:
	return text.to_upper()

func _make_label(rect: Rect2, text: String, font_size: int, color: Color, tracking: int = 0) -> Label:
	var lbl := Label.new()
	lbl.text                 = text
	lbl.position             = rect.position
	lbl.size                 = rect.size
	lbl.custom_minimum_size  = rect.size
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text            = true  # red de seguridad: nunca pisar la columna vecina
	lbl.mouse_filter         = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override("font", _font(tracking))
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _make_separator(rect: Rect2) -> ColorRect:
	var line := ColorRect.new()
	line.position     = rect.position
	line.size         = rect.size
	line.color        = COLOR_SEPARATOR
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line

func _make_img_btn(es_path: String, en_path: String, sz: Vector2, pos: Vector2, cb: Callable) -> TextureButton:
	var btn := TextureButton.new()
	btn.texture_normal      = _ui(es_path, en_path)
	btn.ignore_texture_size = true
	btn.stretch_mode        = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = sz
	btn.position            = pos
	btn.mouse_entered.connect(func() -> void: btn.modulate = BTN_HOVER)
	btn.mouse_exited.connect(func() -> void:  btn.modulate = Color.WHITE)
	btn.pressed.connect(cb)
	return btn

func _make_arrow_btn(path: String, rect: Rect2, cb: Callable) -> TextureButton:
	var btn := TextureButton.new()
	btn.texture_normal      = load(path)
	btn.ignore_texture_size = true
	btn.stretch_mode        = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.position            = rect.position
	btn.size                = rect.size
	btn.custom_minimum_size = rect.size
	btn.mouse_entered.connect(_on_arrow_hover.bind(btn, true))
	btn.mouse_exited.connect(_on_arrow_hover.bind(btn, false))
	btn.pressed.connect(cb)
	return btn

# Una flecha deshabilitada se queda apagada: el hover no la puede "encender".
func _on_arrow_hover(btn: TextureButton, inside: bool) -> void:
	if btn.disabled:
		return
	btn.modulate = ARROW_HOVER if inside else Color.WHITE

# ── Ceniza ────────────────────────────────────────────────────────────────────

func _spawn_ash() -> void:
	for _i in ASH_COUNT:
		var flake := ColorRect.new()
		var sz: float = randf_range(1.5, 3.5)
		flake.size         = Vector2(sz, sz)
		flake.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flake.color        = Color(randf_range(0.88, 1.0), randf_range(0.18, 0.48),
			randf_range(0.0, 0.08), randf_range(0.45, 0.80))
		add_child(flake)
		_animate_flake(flake, true)

func _animate_flake(flake: ColorRect, first: bool = false) -> void:
	var full_dur: float = randf_range(5.0, 12.0)
	var start_x: float  = randf_range(0.0, SCREEN_SIZE.x)
	var drift_x: float  = randf_range(-40.0, 40.0)
	var start_y: float
	var duration: float
	if first:
		start_y  = randf_range(-20.0, SCREEN_SIZE.y)
		duration = full_dur * (ASH_FALL_Y - start_y) / ASH_SPAWN_SPAN
	else:
		start_y  = -8.0
		duration = full_dur
	flake.position = Vector2(start_x, start_y)
	var tween := create_tween()
	tween.tween_property(flake, "position", Vector2(start_x + drift_x, ASH_FALL_Y), duration)
	tween.tween_callback(func() -> void: _animate_flake(flake, false))
