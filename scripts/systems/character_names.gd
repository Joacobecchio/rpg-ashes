extends RefCounted

# Nombres visibles de las opciones de personaje y etiquetas de la ficha.
# Todo se resuelve primero contra I18nManager y solo cae a los consts locales si
# a la clave todavía le falta traducción. Así, agregar la clave al JSON de idioma
# alcanza para que aparezca traducida: no hay que tocar código.
#
# Las tablas están indexadas por ID, no por posición: antes eran arrays paralelos
# (RACES / RACE_NAMES) y cualquier inserción en el medio desalineaba los nombres
# en silencio.
#
# Regla del proyecto: los nombres de facción NUNCA se traducen. Son identidad.

const LANG_EN: String = "en"

# ── Respaldos por idioma ──────────────────────────────────────────────────────

const RACE_ES: Dictionary = {
	"human": "Humano", "elf": "Elfo", "dwarf": "Enano",
	"orc": "Orco", "draconic": "Dracónico", "gnome": "Gnomo",
}
const RACE_EN: Dictionary = {
	"human": "Human", "elf": "Elf", "dwarf": "Dwarf",
	"orc": "Orc", "draconic": "Draconic", "gnome": "Gnome",
}

# I18nManager tiene claves `class.*`, pero son de una lista de clases vieja que
# no coincide con la del juego (barbarian/rogue/mage contra berserker/assassin/
# pyromancer). Hasta que se sincronice, la fuente de los nombres de clase es esta.
const CLASS_ES: Dictionary = {
	"warrior": "Guerrero", "paladin": "Paladín", "berserker": "Berserker",
	"ranger": "Arquero", "assassin": "Asesino", "pyromancer": "Piromante",
	"necromancer": "Nigromante", "inquisitor": "Inquisidor", "warlock": "Brujo",
}
const CLASS_EN: Dictionary = {
	"warrior": "Warrior", "paladin": "Paladin", "berserker": "Berserker",
	"ranger": "Ranger", "assassin": "Assassin", "pyromancer": "Pyromancer",
	"necromancer": "Necromancer", "inquisitor": "Inquisitor", "warlock": "Warlock",
}

const FACTION_NAMES: Dictionary = {
	"ashen_order": "Ashen Order", "black_choir": "Black Choir",
	"hollow_pact": "Hollow Pact", "iron_wolves": "Iron Wolves",
	"emberborn": "Emberborn", "ashen_veil": "Ashen Veil",
	"frostborn_clans": "Frostborn Clans",
}

const GENDER_ES: Dictionary = { "male": "Masculino", "female": "Femenino" }
const GENDER_EN: Dictionary = { "male": "Male", "female": "Female" }

const HEAD_ES: Dictionary = { "base": "Base", "head-1": "Cabeza 1", "head-2": "Cabeza 2" }
const HEAD_EN: Dictionary = { "base": "Base", "head-1": "Head 1", "head-2": "Head 2" }

const LABEL_ES: Dictionary = {
	"name": "Nombre", "race": "Raza", "class": "Clase", "faction": "Facción",
	"gender": "Género", "head": "Cabeza",
	"attributes": "Atributos", "bonuses": "Bonificaciones",
}
const LABEL_EN: Dictionary = {
	"name": "Name", "race": "Race", "class": "Class", "faction": "Faction",
	"gender": "Gender", "head": "Head",
	"attributes": "Attributes", "bonuses": "Bonuses",
}

const STAT_ES: Dictionary = {
	"hp": "HP", "mp": "MP", "atk": "STR", "dex": "DEX", "mag": "INT", "vit": "VIT",
}
const STAT_EN: Dictionary = STAT_ES

const UI_ES: Dictionary = { "name_placeholder": "Tu nombre...", "no_preview": "Sin vista previa" }
const UI_EN: Dictionary = { "name_placeholder": "Your name...", "no_preview": "No preview" }

# ── Claves de I18nManager ─────────────────────────────────────────────────────
# Lo que no figura acá todavía no tiene clave en assets/data/i18n/*.json.

const KEY_LABEL: Dictionary = {
	"name": "characterCreation.label.name",
	"race": "characterCreation.label.race",
	"class": "characterCreation.label.class",
	"faction": "characterCreation.label.faction",
	"gender": "characterCreation.label.gender",
	"head": "characterCreation.label.head",
	"attributes": "characterCreation.attributes",
	"bonuses": "characterCreation.bonuses",
}
const KEY_STAT: Dictionary = {
	"hp": "characterCreation.stats.hp",   "mp": "characterCreation.stats.mp",
	"atk": "characterCreation.stats.str", "dex": "characterCreation.stats.dex",
	"mag": "characterCreation.stats.int", "vit": "characterCreation.stats.vit",
}
const KEY_RACE_PREFIX:   String = "race."
const KEY_GENDER_PREFIX: String = "characterCreation.gender."
const KEY_HEAD_PREFIX:   String = "characterCreation.headVariant."

# ── API ───────────────────────────────────────────────────────────────────────

static func race(id: String, lang: String) -> String:
	return _t(KEY_RACE_PREFIX + id, _pick(RACE_ES, RACE_EN, lang, id))

# Sin clave de i18n propia todavía — ver comentario de CLASS_ES.
static func char_class(id: String, lang: String) -> String:
	return _pick(CLASS_ES, CLASS_EN, lang, id)

static func faction(id: String) -> String:
	return String(FACTION_NAMES.get(id, id))

static func gender(id: String, lang: String) -> String:
	return _t(KEY_GENDER_PREFIX + id, _pick(GENDER_ES, GENDER_EN, lang, id))

static func head(id: String, lang: String) -> String:
	if id.is_empty():
		return ""
	return _t(KEY_HEAD_PREFIX + id, _pick(HEAD_ES, HEAD_EN, lang, id))

static func label(key: String, lang: String) -> String:
	return _t(String(KEY_LABEL.get(key, "")), _pick(LABEL_ES, LABEL_EN, lang, key))

static func stat(key: String, lang: String) -> String:
	return _t(String(KEY_STAT.get(key, "")), _pick(STAT_ES, STAT_EN, lang, key))

static func ui(key: String, lang: String) -> String:
	return _pick(UI_ES, UI_EN, lang, key)

# Todos los valores que puede llegar a mostrar una fila de selector, para
# dimensionar la fuente contra el peor caso y no contra la selección inicial.
static func selector_samples(lang: String) -> Array[String]:
	var out: Array[String] = []
	for id in RACE_ES:
		out.append(race(String(id), lang))
	for id in CLASS_ES:
		out.append(char_class(String(id), lang))
	for id in FACTION_NAMES:
		out.append(faction(String(id)))
	for id in GENDER_ES:
		out.append(gender(String(id), lang))
	for id in HEAD_ES:
		out.append(head(String(id), lang))
	return out

# ── Interno ───────────────────────────────────────────────────────────────────

static func _pick(es: Dictionary, en: Dictionary, lang: String, key: String) -> String:
	var table: Dictionary = en if lang == LANG_EN else es
	return String(table.get(key, key))

# I18nManager.t() devuelve la clave cuando no la encuentra: esa es la señal de
# "todavía no está traducida" y ahí entra el respaldo local.
static func _t(key: String, fallback: String) -> String:
	if key.is_empty():
		return fallback
	var out: String = I18nManager.t(key)
	return fallback if out == key else out
