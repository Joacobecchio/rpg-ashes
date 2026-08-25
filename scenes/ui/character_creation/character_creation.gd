extends Control

# ── Opciones ──────────────────────────────────────────────────────────────────

const RACES: Array[String]        = ["human", "elf", "dwarf", "orc", "draconic", "gnome"]
const RACE_NAMES: Array[String]   = ["Humano", "Elfo", "Enano", "Orco", "Dracónico", "Gnomo"]
const CLASSES: Array[String]      = ["warrior", "paladin", "berserker", "ranger", "assassin", "pyromancer", "necromancer", "inquisitor", "warlock"]
const CLASS_NAMES: Array[String]  = ["Guerrero", "Paladín", "Berserker", "Arquero", "Asesino", "Piromante", "Nigromante", "Inquisidor", "Brujo"]
const FACTIONS: Array[String]     = ["ashen_order", "black_choir", "hollow_pact", "iron_wolves", "emberborn", "ashen_veil", "frostborn_clans"]
const FACTION_NAMES: Array[String]= ["Ashen Order", "Black Choir", "Hollow Pact", "Iron Wolves", "Emberborn", "Ashen Veil", "Frostborn Clans"]
const GENDERS: Array[String]      = ["male", "female"]
const GENDER_NAMES: Array[String] = ["Masculino", "Femenino"]

const BODY_IMAGES: Dictionary = {
	"human_male":   "res://assets/images/characters/human/male/base-front.png",
	"human_female": "res://assets/images/characters/human/female/base-front.png",
	"elf_male":     "res://assets/images/characters/elf/male/base-front.png",
	"elf_female":   "res://assets/images/characters/elf/female/base-front.png",
}

const STAT_COLORS: Dictionary = {
	"hp":  Color(0.80, 0.12, 0.12),
	"mp":  Color(0.15, 0.40, 0.90),
	"atk": Color(0.90, 0.55, 0.10),
	"dex": Color(0.20, 0.75, 0.30),
	"mag": Color(0.60, 0.20, 0.90),
	"vit": Color(0.85, 0.78, 0.20),
}

# ── Layout ────────────────────────────────────────────────────────────────────
# Los labels (NOMBRE/RAZA/… y HP/MP/…) están pintados DENTRO de los PNG de los
# recuadros. El contenido dinámico no puede usar píxeles fijos: se ancla a
# fracciones del recuadro y se resuelve contra el Rect2 realmente dibujado.
# Si mañana se mueve o redimensiona un recuadro, el contenido lo sigue solo.
#
# Las fracciones están medidas sobre el arte original. El arte ES y el EN tienen
# proporciones distintas (recuadro-left 1.500 vs box-character 1.753), así que
# hay un set por idioma.

# Anclaje del recuadro dentro de su caja cuando sobra espacio tras el ajuste.
const ANCHOR_TOP_LEFT:    Vector2 = Vector2(0.0, 0.0)
const ANCHOR_BOTTOM_LEFT: Vector2 = Vector2(0.0, 1.0)

# Cajas disponibles en pantalla para cada recuadro. La textura se ajusta DENTRO
# de la caja preservando su relación de aspecto (nunca se deforma).
const LEFT_BOX:    Rect2 = Rect2(12,  52,  606, 406)
const STATS_BOX:   Rect2 = Rect2(12,  446, 360, 238)
const BONUS_BOX:   Rect2 = Rect2(380, 446, 258, 238)
const PREVIEW_BOX: Rect2 = Rect2(646, 20,  622, 632)

# Fracciones del recuadro izquierdo (selectores) y del de atributos.
#   name_box   : caja de texto del nombre, pintada en el PNG (x, y, w, h)
#   sel_rows   : centro vertical de RAZA / CLASE / FACCION / GENERO
#   head_row   : centro vertical de CABEZA (sin control — ver gap documentado)
#   sel_row_h  : alto de una fila de selector
#   label_end  : donde termina el texto del label pintado
#   row_end    : donde termina la línea separadora de la fila
#   stat_rows  : centro vertical de HP / MP / STR / DEX / INT / VIT
#   stat_row_h : alto de una fila de atributo
#   slot_x0/x1 : extremos del slot rectangular donde van número y barra
#   bonus_body : interior libre del recuadro de bonificaciones, por debajo del
#                título pintado (medido sobre el PNG: ES 0.023-0.843 x 0.353-0.866,
#                EN 0.020-0.845 x 0.352-0.872, menos un margen de respiro)
const LAYOUT_ES: Dictionary = {
	"name_box":   Rect2(0.221, 0.278, 0.592, 0.073),
	"sel_rows":   [0.4033, 0.4663, 0.5312, 0.5947],
	"head_row":   0.6523,
	"sel_row_h":  0.0638,
	"label_end":  0.344,
	"row_end":    0.800,
	"stat_rows":  [0.4005, 0.4875, 0.5722, 0.6553, 0.7400, 0.8220],
	"stat_row_h": 0.0843,
	"slot_x0":    0.186,
	"slot_x1":    0.838,
	"bonus_body": Rect2(0.055, 0.385, 0.760, 0.455),
}
const LAYOUT_EN: Dictionary = {
	"name_box":   Rect2(0.185, 0.303, 0.633, 0.088),
	"sel_rows":   [0.4554, 0.5348, 0.6155, 0.6938],
	"head_row":   0.7683,
	"sel_row_h":  0.0795,
	"label_end":  0.305,
	"row_end":    0.828,
	"stat_rows":  [0.4023, 0.4875, 0.5670, 0.6466, 0.7290, 0.8142],
	"stat_row_h": 0.0843,
	"slot_x0":    0.186,
	"slot_x1":    0.825,
	"bonus_body": Rect2(0.052, 0.383, 0.765, 0.452),
}

# Ventana interior del recuadro de vista previa (donde entra el personaje).
const PREVIEW_WINDOW: Rect2 = Rect2(0.050, 0.300, 0.830, 0.570)

# Márgenes y proporciones internas, en fracción del elemento que las contiene.
const SEL_VALUE_PAD:   float = 0.012  # separación label/flecha, en fracción del ancho del recuadro
const SEL_ARROW_H:     float = 0.50   # alto de flecha, en fracción del alto de fila
const SEL_FONT_RATIO:  float = 0.48   # tamaño de fuente, en fracción del alto de fila
const NAME_FONT_RATIO: float = 0.55   # tamaño de fuente, en fracción del alto de la caja de nombre
const STAT_FONT_RATIO: float = 0.55   # tamaño de fuente, en fracción del alto de fila
const STAT_VALUE_W:    float = 0.24   # ancho del número, en fracción del slot
const STAT_BAR_H:      float = 0.34   # alto de la barra, en fracción del alto de fila
const STAT_SLOT_PAD:   float = 0.02   # padding interno del slot, en fracción del slot
const STAT_GAP:        float = 0.03   # separación número/barra, en fracción del slot
const NAME_BOX_INSET:  float = 3.0    # px que se recorta la caja de nombre para no pisar el marco

const SEL_FONT_RANGE:  Vector2i = Vector2i(10, 15)
const NAME_FONT_RANGE: Vector2i = Vector2i(11, 18)
const STAT_FONT_RANGE: Vector2i = Vector2i(9, 14)

# Techos de referencia para las barras de atributos (no es balance: solo escala visual).
const STAT_BAR_MAX: Dictionary = {
	"hp": 1500, "mp": 900, "atk": 30, "dex": 30, "mag": 30, "vit": 25,
}

const STAT_KEYS: Array[String] = ["hp", "mp", "atk", "dex", "mag", "vit"]

# ── Panel de bonificaciones ───────────────────────────────────────────────────
# Traduce las claves de StatsSystem a las siglas que el arte ya pinta en el
# recuadro de atributos. No se inventa vocabulario nuevo: atk=STR, mag=INT.
const STAT_ABBR: Dictionary = {
	"hp": "HP", "mp": "MP", "atk": "STR", "dex": "DEX", "mag": "INT", "vit": "VIT",
}

# Filas del panel, en orden de arriba hacia abajo.
const BONUS_ROWS: Array[String] = ["attack", "affinity", "faction", "compat"]

# Solo estas claves de FACTIONS son bonus planos de atributo (region no lo es).
const FACTION_BONUS_KEYS: Array[String] = ["atk", "dex", "mag", "vit"]

# Cuántos multiplicadores de clase se muestran en la fila de afinidad.
const AFFINITY_COUNT: int = 2
# Candidatos a afinidad: solo los atributos que el jugador ve en el panel de al
# lado. armor y mres tienen multiplicador pero no sigla en el arte — ver reporte.
const AFFINITY_KEYS: Array[String] = STAT_KEYS

const MULT_SIGN:  String = "\u00d7"
const BONUS_SEP:  String = "   "

const BONUS_LABEL_W:   float = 0.30  # ancho de la columna de etiqueta, en fracción del interior
const BONUS_COL_GAP:   float = 0.03  # separación etiqueta/valor, en fracción del interior
const BONUS_LABEL_FONT_RANGE: Vector2i = Vector2i(7, 11)
const BONUS_VALUE_FONT_RANGE: Vector2i = Vector2i(8, 13)

const BONUS_LABEL_COLOR: Color = Color(0.62, 0.55, 0.40)
const BONUS_VALUE_COLOR: Color = Color(0.92, 0.86, 0.66)

# Color por nivel de compatibilidad, indexado por el valor de is_compatible().
const COMPAT_COLORS: Array[Color] = [
	Color(0.78, 0.26, 0.22),  # 0 — rechazo (rojo apagado)
	Color(0.74, 0.72, 0.68),  # 1 — tolerada (neutro)
	Color(0.96, 0.78, 0.32),  # 2 — afinidad natural (dorado)
]

# Textos del panel por idioma. Mismo criterio que LAYOUT_ES/LAYOUT_EN: se resuelve
# por _lang(), no se hardcodea español suelto en el código.
const BONUS_TEXT_ES: Dictionary = {
	"labels": { "attack": "Ataque", "affinity": "Clase", "faction": "Facción", "compat": "Vínculo" },
	"attack": { "melee": "Cuerpo a cuerpo", "ranged": "Distancia", "magic": "Mágico" },
	"compat": ["Rechazo", "Tolerada", "Afinidad natural"],
	"empty":  "—",
}
const BONUS_TEXT_EN: Dictionary = {
	"labels": { "attack": "Attack", "affinity": "Class", "faction": "Faction", "compat": "Bond" },
	"attack": { "melee": "Melee", "ranged": "Ranged", "magic": "Magic" },
	"compat": ["Rejected", "Tolerated", "Natural affinity"],
	"empty":  "—",
}

const ARROW_LEFT_PATH:  String = "res://assets/images/ui/character-creation/buttons/arrows/arrow-left.png"
const ARROW_RIGHT_PATH: String = "res://assets/images/ui/character-creation/buttons/arrows/arrow-right.png"

# ── Escenas ───────────────────────────────────────────────────────────────────

const MAIN_MENU_SCENE: String = "res://scenes/ui/main_menu/main_menu.tscn"
const NEW_GAME_SCENE:  String = "res://scenes/world/valdrek/valdrek.tscn"

# ── Estado ────────────────────────────────────────────────────────────────────

var race_idx:    int = 0
var class_idx:   int = 0
var faction_idx: int = 0
var gender_idx:  int = 0

var _name_input:  LineEdit
var _preview_img: TextureRect
var _stat_bars:   Dictionary = {}
var _stat_labels: Dictionary = {}
var _sel_labels:  Dictionary = {}
var _bonus_values: Dictionary = {}

# Rect2 realmente ocupado por cada recuadro en pantalla. Todo el contenido
# dinámico se posiciona contra esto, no contra píxeles hardcodeados.
var _left_rect:  Rect2 = Rect2()
var _stats_rect: Rect2 = Rect2()
var _bonus_rect: Rect2 = Rect2()

# Ancho completo de la barra de atributos (se calcula al construir el panel).
var _bar_full_w: float = 0.0

# ── Idioma y assets ───────────────────────────────────────────────────────────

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
	# Fondo
	var bg := TextureRect.new()
	bg.texture      = load("res://assets/images/ui/character-creation/background.png")
	bg.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size         = Vector2(1280, 720)
	bg.position     = Vector2.ZERO
	add_child(bg)

	_spawn_ash()

	# Título — PNG 1536×1024 (ratio 1.5). Parte superior del PNG queda fuera de pantalla;
	# la parte visible contiene el texto del título.
	var title := TextureRect.new()
	title.texture      = _ui(
		"res://assets/images/ui/character-creation/title/es/crea-tu-personaje.png",
		"res://assets/images/ui/character-creation/title/en/create-your-character.png")
	title.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_SCALE
	title.size         = Vector2(536, 357)
	title.position     = Vector2(372, -118)
	add_child(title)

	# ── Frames (se agregan antes que los botones flotantes para z-order correcto)

	# Panel izquierdo (selectores) — labels NOMBRE/RAZA/etc. están en la imagen
	_left_rect = _add_frame(_ui(
		"res://assets/images/ui/character-creation/box/es/recuadro-left.png",
		"res://assets/images/ui/character-creation/box/en/box-character.png"), LEFT_BOX)

	_build_left_panel()

	# Panel atributos (bottom-left) — labels HP/MP/etc. están en la imagen
	_stats_rect = _add_frame(_ui(
		"res://assets/images/ui/character-creation/box/es/recuadro-right.png",
		"res://assets/images/ui/character-creation/box/en/box-right.png"), STATS_BOX)

	_build_attr_panel()

	# Panel bonificaciones (bottom-center) — interior libre, todo el contenido es
	# dinámico. Anclado abajo para compartir base con el panel de atributos.
	_bonus_rect = _add_frame(_ui(
		"res://assets/images/ui/character-creation/box/es/recuadro-bonificaciones.png",
		"res://assets/images/ui/character-creation/box/en/box-bonuses.png"),
		BONUS_BOX, ANCHOR_BOTTOM_LEFT)

	_build_bonus_panel()

	# Panel vista previa (derecho)
	var preview_rect: Rect2 = _add_frame(_ui(
		"res://assets/images/ui/character-creation/box/es/recuadro-vista-previa.png",
		"res://assets/images/ui/character-creation/box/en/box-preview.png"), PREVIEW_BOX)

	_build_preview_panel(preview_rect)

	# ── Botones encima de los frames (z-order: se agregan al final)

	# Botón VOLVER — mismo ancho que COMENZAR (264), alto según ratio 1350:464 ≈ 2.91
	add_child(_make_img_btn(
		"res://assets/images/ui/character-creation/buttons/es/volver.png",
		"res://assets/images/ui/character-creation/buttons/en/back.png",
		Vector2(264, 91), Vector2(18, 12), _on_back))

	# Botón COMENZAR — PNG 1536×1024 (ratio 1.5), tamaño exact-ratio
	add_child(_make_img_btn(
		"res://assets/images/ui/character-creation/buttons/es/comenzar.png",
		"res://assets/images/ui/character-creation/buttons/en/start-game.png",
		Vector2(264, 176), Vector2(970, 544), _on_start))

# ── Panel izquierdo ───────────────────────────────────────────────────────────

func _build_left_panel() -> void:
	var lay: Dictionary = _layout()

	# Caja de nombre: el rectángulo claro ya está pintado en el PNG; el LineEdit
	# se calza dentro, con un inset para no comerse el marco.
	var box: Rect2 = _sub_rect(_left_rect, lay["name_box"]).grow(-NAME_BOX_INSET)
	_name_input = LineEdit.new()
	_name_input.placeholder_text    = "Tu nombre..."
	_name_input.position            = box.position
	_name_input.size                = box.size
	_name_input.custom_minimum_size = box.size
	_name_input.add_theme_font_size_override("font_size", _font_size(box.size.y, NAME_FONT_RATIO, NAME_FONT_RANGE))
	_name_input.add_theme_color_override("font_color", Color(0.92, 0.85, 0.68))
	var style := StyleBoxFlat.new()
	style.bg_color            = Color(0.10, 0.07, 0.05, 0.85)
	style.border_color        = Color(0.45, 0.28, 0.10, 0.8)
	style.border_width_bottom = 1
	style.border_width_top    = 1
	style.border_width_left   = 1
	style.border_width_right  = 1
	_name_input.add_theme_stylebox_override("normal", style)
	add_child(_name_input)

	# Una fila por selector, alineada al label pintado en el PNG.
	# CABEZA (lay["head_row"]) existe en la imagen pero todavía no tiene control.
	var keys: Array[String] = ["race", "class", "faction", "gender"]
	var rows: Array = lay["sel_rows"]
	for i in keys.size():
		_build_selector_row(keys[i], float(rows[i]))

# Construye una fila del panel izquierdo a partir de la fracción vertical del
# label que ya está pintado en el recuadro.
func _build_selector_row(key: String, row_frac: float) -> void:
	var lay: Dictionary = _layout()
	var row_h: float    = _left_rect.size.y * float(lay["sel_row_h"])
	var center_y: float = _frac_y(_left_rect, row_frac)
	var pad: float      = _left_rect.size.x * SEL_VALUE_PAD
	var x_start: float  = _frac_x(_left_rect, float(lay["label_end"])) + pad
	var x_end: float    = _frac_x(_left_rect, float(lay["row_end"])) - pad

	# La flecha se dibuja a SEL_ARROW_H de la fila, pero el botón ocupa la fila
	# completa: el área clickeable no depende de lo finito que sea el sprite.
	var arrow_w: float = row_h * SEL_ARROW_H * _tex_ratio(ARROW_LEFT_PATH)
	var row_top: float = center_y - row_h * 0.5

	add_child(_make_arrow_btn(ARROW_LEFT_PATH,
		Rect2(x_start, row_top, arrow_w, row_h), func() -> void: _change(key, -1)))

	var val_lbl := Label.new()
	val_lbl.position             = Vector2(x_start + arrow_w, row_top)
	val_lbl.size                 = Vector2(x_end - x_start - arrow_w * 2.0, row_h)
	val_lbl.custom_minimum_size  = val_lbl.size
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_size_override("font_size", _font_size(row_h, SEL_FONT_RATIO, SEL_FONT_RANGE))
	val_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.65))
	_sel_labels[key] = val_lbl
	add_child(val_lbl)

	add_child(_make_arrow_btn(ARROW_RIGHT_PATH,
		Rect2(x_end - arrow_w, row_top, arrow_w, row_h), func() -> void: _change(key, 1)))

# ── Panel atributos ───────────────────────────────────────────────────────────

func _build_attr_panel() -> void:
	# Cada fila se alinea con su label pintado (HP/MP/STR/DEX/INT/VIT) y el
	# número + barra viven dentro del slot rectangular del PNG.
	var lay: Dictionary = _layout()
	var rows: Array     = lay["stat_rows"]
	var row_h: float    = _stats_rect.size.y * float(lay["stat_row_h"])
	var slot_x0: float  = _frac_x(_stats_rect, float(lay["slot_x0"]))
	var slot_x1: float  = _frac_x(_stats_rect, float(lay["slot_x1"]))
	var slot_w: float   = slot_x1 - slot_x0
	var pad: float      = slot_w * STAT_SLOT_PAD
	var gap: float      = slot_w * STAT_GAP
	var value_w: float  = slot_w * STAT_VALUE_W
	var bar_h: float    = maxf(4.0, row_h * STAT_BAR_H)
	var font: int       = _font_size(row_h, STAT_FONT_RATIO, STAT_FONT_RANGE)

	_bar_full_w = slot_w - pad * 2.0 - value_w - gap

	for i in STAT_KEYS.size():
		var key: String     = STAT_KEYS[i]
		var center_y: float = _frac_y(_stats_rect, float(rows[i]))

		var val_lbl := Label.new()
		val_lbl.position             = Vector2(slot_x0 + pad, center_y - row_h * 0.5)
		val_lbl.size                 = Vector2(value_w, row_h)
		val_lbl.custom_minimum_size  = val_lbl.size
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
		val_lbl.add_theme_font_size_override("font_size", font)
		val_lbl.add_theme_color_override("font_color", Color(0.88, 0.82, 0.62))
		_stat_labels[key] = val_lbl
		add_child(val_lbl)

		var bar_pos := Vector2(slot_x0 + pad + value_w + gap, center_y - bar_h * 0.5)

		var bar_bg := ColorRect.new()
		bar_bg.size     = Vector2(_bar_full_w, bar_h)
		bar_bg.position = bar_pos
		bar_bg.color    = Color(0.08, 0.06, 0.04)
		add_child(bar_bg)

		var bar := ColorRect.new()
		bar.size     = Vector2(_bar_full_w, bar_h)
		bar.position = bar_pos
		bar.color    = STAT_COLORS.get(key, Color(0.7, 0.7, 0.7))
		_stat_bars[key] = bar
		add_child(bar)

# ── Panel bonificaciones ──────────────────────────────────────────────────────

# El recuadro no trae labels pintados: se dibujan etiqueta y valor por fila,
# dentro del interior libre que queda por debajo del título "Bonificaciones".
func _build_bonus_panel() -> void:
	var body: Rect2   = _sub_rect(_bonus_rect, _layout()["bonus_body"])
	var row_h: float  = body.size.y / float(BONUS_ROWS.size())
	var label_w: float = body.size.x * BONUS_LABEL_W
	var gap: float     = body.size.x * BONUS_COL_GAP
	var value_w: float = body.size.x - label_w - gap

	# El texto cambia con la selección: el tamaño de fuente se calcula una sola
	# vez contra el peor caso posible, así ninguna combinación desborda ni la
	# tipografía salta al mover las flechas.
	var txt: Dictionary = _bonus_text()
	var label_font: int = _fit_font(_label_samples(), label_w, BONUS_LABEL_FONT_RANGE)
	var value_font: int = _fit_font(_value_samples(), value_w, BONUS_VALUE_FONT_RANGE)

	for i in BONUS_ROWS.size():
		var key: String = BONUS_ROWS[i]
		var top: float  = body.position.y + row_h * float(i)

		var name_lbl := _make_bonus_label(
			Rect2(body.position.x, top, label_w, row_h), label_font, BONUS_LABEL_COLOR)
		name_lbl.text = txt["labels"][key]
		add_child(name_lbl)

		var val_lbl := _make_bonus_label(
			Rect2(body.position.x + label_w + gap, top, value_w, row_h), value_font, BONUS_VALUE_COLOR)
		_bonus_values[key] = val_lbl
		add_child(val_lbl)

func _make_bonus_label(rect: Rect2, font: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.position             = rect.position
	lbl.size                 = rect.size
	lbl.custom_minimum_size  = rect.size
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text            = true  # red de seguridad: nunca pisar el marco
	lbl.add_theme_font_size_override("font_size", font)
	lbl.add_theme_color_override("font_color", color)
	return lbl

func _refresh_bonus_panel() -> void:
	var char_class: String = CLASSES[class_idx]
	var faction: String    = FACTIONS[faction_idx]
	var txt: Dictionary    = _bonus_text()

	_bonus_values["attack"].text   = _attack_type_text(char_class)
	_bonus_values["affinity"].text = _class_affinity_text(char_class)
	_bonus_values["faction"].text  = _faction_bonus_text(faction)

	# La matriz de compatibilidad estaba diseñada y sin usar: esta es la única
	# superficie donde el jugador ve si su combinación tiene sentido en el mundo.
	var compat: int = clampi(StatsSystem.is_compatible(char_class, faction), 0, COMPAT_COLORS.size() - 1)
	var compat_lbl: Label = _bonus_values["compat"]
	compat_lbl.text = txt["compat"][compat]
	compat_lbl.add_theme_color_override("font_color", COMPAT_COLORS[compat])

# ── Textos del panel de bonificaciones ────────────────────────────────────────

func _bonus_text() -> Dictionary:
	return BONUS_TEXT_EN if _lang() == "en" else BONUS_TEXT_ES

func _attack_type_text(char_class: String) -> String:
	var txt: Dictionary  = _bonus_text()
	var atype: String    = StatsSystem.CLASSES.get(char_class, {}).get("attack_type", "")
	return txt["attack"].get(atype, txt["empty"])

# Los AFFINITY_COUNT multiplicadores más altos de la clase. Empates: gana el
# primero en AFFINITY_KEYS, para que el orden no dependa del sort.
func _class_affinity_text(char_class: String) -> String:
	var mult: Dictionary = StatsSystem.CLASSES.get(char_class, {})
	if mult.is_empty():
		return _bonus_text()["empty"]

	var picked: Array[String] = []
	for _i in AFFINITY_COUNT:
		var best: String   = ""
		var best_v: float  = -INF
		for key in AFFINITY_KEYS:
			if picked.has(key):
				continue
			var v: float = float(mult.get(key, 0.0))
			if v > best_v:
				best_v = v
				best   = key
		if best.is_empty():
			break
		picked.append(best)

	var parts: PackedStringArray = PackedStringArray()
	for key in picked:
		parts.append("%s %s%s" % [STAT_ABBR[key], MULT_SIGN, _fmt_mult(float(mult[key]))])
	return BONUS_SEP.join(parts)

func _faction_bonus_text(faction: String) -> String:
	var f: Dictionary = StatsSystem.FACTIONS.get(faction, {})
	var parts: PackedStringArray = PackedStringArray()
	for key in FACTION_BONUS_KEYS:
		var v: int = int(f.get(key, 0))
		if v == 0:
			continue
		parts.append("%s%d %s" % ["+" if v > 0 else "", v, STAT_ABBR[key]])
	if parts.is_empty():
		return _bonus_text()["empty"]
	return BONUS_SEP.join(parts)

# 1.5 -> "1.5", 1.0 -> "1", 0.75 -> "0.75". Sin ceros de relleno.
func _fmt_mult(value: float) -> String:
	var s: String = "%.2f" % value
	while s.ends_with("0"):
		s = s.left(s.length() - 1)
	if s.ends_with("."):
		s = s.left(s.length() - 1)
	return s

# Todos los textos que puede llegar a mostrar cada columna, para dimensionar la
# fuente contra el peor caso en vez de contra la selección inicial.
func _label_samples() -> Array[String]:
	var out: Array[String] = []
	for key in BONUS_ROWS:
		out.append(_bonus_text()["labels"][key])
	return out

func _value_samples() -> Array[String]:
	var out: Array[String] = []
	var txt: Dictionary = _bonus_text()
	for value in txt["attack"].values():
		out.append(String(value))
	for value in txt["compat"]:
		out.append(String(value))
	for char_class in CLASSES:
		out.append(_class_affinity_text(char_class))
	for faction in FACTIONS:
		out.append(_faction_bonus_text(faction))
	return out

# Mayor tamaño del rango con el que TODAS las muestras entran en max_w.
func _fit_font(samples: Array[String], max_w: float, limits: Vector2i) -> int:
	var font: Font = get_theme_font("font", "Label")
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

# ── Panel vista previa ────────────────────────────────────────────────────────

func _build_preview_panel(frame_rect: Rect2) -> void:
	# El personaje se centra en la ventana interior del recuadro, sin deformarse.
	var window: Rect2 = _sub_rect(frame_rect, PREVIEW_WINDOW)
	_preview_img = TextureRect.new()
	_preview_img.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	_preview_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_img.position     = window.position
	_preview_img.size         = window.size
	add_child(_preview_img)

# ── Lógica de selección ───────────────────────────────────────────────────────

func _change(key: String, delta: int) -> void:
	match key:
		"race":    race_idx    = wrapi(race_idx    + delta, 0, RACES.size())
		"class":   class_idx   = wrapi(class_idx   + delta, 0, CLASSES.size())
		"faction": faction_idx = wrapi(faction_idx + delta, 0, FACTIONS.size())
		"gender":  gender_idx  = wrapi(gender_idx  + delta, 0, GENDERS.size())
	_refresh()

func _refresh() -> void:
	_sel_labels["race"].text    = RACE_NAMES[race_idx]
	_sel_labels["class"].text   = CLASS_NAMES[class_idx]
	_sel_labels["faction"].text = FACTION_NAMES[faction_idx]
	_sel_labels["gender"].text  = GENDER_NAMES[gender_idx]

	var body_key: String = RACES[race_idx] + "_" + GENDERS[gender_idx]
	var img_path: String = BODY_IMAGES.get(body_key,
		"res://assets/images/characters/human/male/base-front.png")
	_preview_img.texture = load(img_path)

	var s: Dictionary = StatsSystem.create_character(RACES[race_idx], CLASSES[class_idx], FACTIONS[faction_idx])
	for key in _stat_bars:
		var val: int = s.get(key, 0)
		if key == "hp": val = s.get("max_hp", 100)
		if key == "mp": val = s.get("max_mp", 100)
		var pct: float = clampf(float(val) / float(STAT_BAR_MAX.get(key, 100)), 0.0, 1.0)
		_stat_bars[key].size.x = _bar_full_w * pct
		_stat_labels[key].text = str(val)

	_refresh_bonus_panel()

# ── Acciones ──────────────────────────────────────────────────────────────────

func _on_back() -> void:
	Transition.to_scene(MAIN_MENU_SCENE)

func _on_start() -> void:
	var char_name: String = _name_input.text.strip_edges()
	if char_name.is_empty():
		char_name = RACE_NAMES[race_idx]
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
	# El jugador debe usar los datos recién creados, no un save previo:
	# se marca el save como ya aplicado para que player.gd no lo lea.
	GameManager.save_applied = true

# ── Helpers UI ────────────────────────────────────────────────────────────────

func _make_img_btn(es_path: String, en_path: String, sz: Vector2, pos: Vector2, cb: Callable) -> TextureButton:
	var btn := TextureButton.new()
	btn.texture_normal      = _ui(es_path, en_path)
	btn.ignore_texture_size = true
	btn.stretch_mode        = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.custom_minimum_size = sz
	btn.position            = pos
	btn.mouse_entered.connect(func(): btn.modulate = Color(1.15, 1.05, 0.85))
	btn.mouse_exited.connect(func():  btn.modulate = Color.WHITE)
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
	btn.mouse_entered.connect(func() -> void: btn.modulate = Color(1.20, 1.08, 0.85))
	btn.mouse_exited.connect(func() -> void:  btn.modulate = Color.WHITE)
	btn.pressed.connect(cb)
	return btn

# ── Helpers de layout ─────────────────────────────────────────────────────────

# Set de fracciones del idioma activo: el arte ES y el EN no tienen las mismas
# proporciones, así que las filas no caen en la misma fracción del recuadro.
func _layout() -> Dictionary:
	return LAYOUT_EN if _lang() == "en" else LAYOUT_ES

# Ajusta la textura dentro de `box` preservando su relación de aspecto (anclada
# arriba a la izquierda), la agrega al árbol y devuelve el Rect2 que ocupa.
func _add_frame(tex: Texture2D, box: Rect2, anchor: Vector2 = ANCHOR_TOP_LEFT) -> Rect2:
	var rect: Rect2 = _fit_rect(tex.get_size(), box, anchor)
	var frame := TextureRect.new()
	frame.texture      = tex
	frame.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.position     = rect.position
	frame.size         = rect.size
	add_child(frame)
	return rect

func _fit_rect(tex_size: Vector2, box: Rect2, anchor: Vector2 = ANCHOR_TOP_LEFT) -> Rect2:
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return box
	var factor: float = minf(box.size.x / tex_size.x, box.size.y / tex_size.y)
	var size: Vector2 = (tex_size * factor).round()
	return Rect2(box.position + (box.size - size) * anchor, size)

func _frac_x(rect: Rect2, frac: float) -> float:
	return rect.position.x + rect.size.x * frac

func _frac_y(rect: Rect2, frac: float) -> float:
	return rect.position.y + rect.size.y * frac

# Convierte un rect expresado en fracciones del recuadro a píxeles de pantalla.
func _sub_rect(rect: Rect2, frac: Rect2) -> Rect2:
	return Rect2(rect.position + rect.size * frac.position, rect.size * frac.size)

func _font_size(row_h: float, ratio: float, limits: Vector2i) -> int:
	return int(clampf(roundf(row_h * ratio), float(limits.x), float(limits.y)))

func _tex_ratio(path: String) -> float:
	var tex: Texture2D = load(path)
	var sz: Vector2 = tex.get_size()
	return 1.0 if sz.y <= 0.0 else sz.x / sz.y

func _spawn_ash() -> void:
	for i in 45:
		var flake := ColorRect.new()
		var sz := randf_range(1.5, 3.5)
		flake.size  = Vector2(sz, sz)
		flake.color = Color(randf_range(0.88,1.0), randf_range(0.18,0.48), randf_range(0.0,0.08), randf_range(0.45,0.80))
		add_child(flake)
		_animate_flake(flake, true)

func _animate_flake(flake: ColorRect, first: bool = false) -> void:
	var full_dur := randf_range(5.0, 12.0)
	var start_x  := randf_range(0.0, 1280.0)
	var drift_x  := randf_range(-40.0, 40.0)
	var start_y: float
	var duration: float
	if first:
		start_y  = randf_range(-20.0, 720.0)
		duration = full_dur * (735.0 - start_y) / 755.0
	else:
		start_y  = -8.0
		duration = full_dur
	flake.position = Vector2(start_x, start_y)
	var tween := create_tween()
	tween.tween_property(flake, "position", Vector2(start_x + drift_x, 735.0), duration)
	tween.tween_callback(func(): _animate_flake(flake, false))
