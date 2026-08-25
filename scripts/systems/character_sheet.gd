extends RefCounted

# Vocabulario de la ficha de personaje y las derivaciones que se le muestran al
# jugador. Sin nodos y sin estado: hoy lo usa la pantalla de creación, mañana lo
# puede usar la ficha in-game sin arrastrar UI.
#
# No define balance: lee de StatsSystem y lo traduce a texto.

# ── Atributos visibles ────────────────────────────────────────────────────────
# Orden de arriba hacia abajo. Las claves son las de StatsSystem: evita "str" e
# "int" porque son reservadas en GDScript, por eso atk=STR y mag=INT.
const STAT_KEYS: Array[String] = ["hp", "mp", "atk", "dex", "mag", "vit"]

const STAT_ABBR: Dictionary = {
	"hp": "HP", "mp": "MP", "atk": "STR", "dex": "DEX", "mag": "INT", "vit": "VIT",
}

# ── Filas de bonificaciones ───────────────────────────────────────────────────
const BONUS_ROWS: Array[String] = ["attack", "affinity", "faction", "compat"]

# Solo estas claves de FACTIONS son bonus planos de atributo (region no lo es).
const FACTION_BONUS_KEYS: Array[String] = ["atk", "dex", "mag", "vit"]

# Cuántos multiplicadores de clase se muestran en la fila de afinidad.
const AFFINITY_COUNT: int = 2
# Candidatos a afinidad: solo los atributos que el jugador ve en el panel de al
# lado. armor y mres tienen multiplicador pero no sigla — ver reporte.
const AFFINITY_KEYS: Array[String] = STAT_KEYS

const MULT_SIGN: String = "×"
const BONUS_SEP: String = "   "

# Color por nivel de compatibilidad, indexado por el valor de is_compatible().
const COMPAT_COLORS: Array[Color] = [
	Color(0.78, 0.26, 0.22),  # 0 — rechazo (rojo apagado)
	Color(0.74, 0.72, 0.68),  # 1 — tolerada (neutro)
	Color(0.96, 0.78, 0.32),  # 2 — afinidad natural (dorado)
]

const TEXT_ES: Dictionary = {
	"labels": { "attack": "Ataque", "affinity": "Clase", "faction": "Facción", "compat": "Vínculo" },
	"attack": { "melee": "Cuerpo a cuerpo", "ranged": "Distancia", "magic": "Mágico" },
	"compat": ["Rechazo", "Tolerada", "Afinidad natural"],
	"empty":  "—",
}
const TEXT_EN: Dictionary = {
	"labels": { "attack": "Attack", "affinity": "Class", "faction": "Faction", "compat": "Bond" },
	"attack": { "melee": "Melee", "ranged": "Ranged", "magic": "Magic" },
	"compat": ["Rejected", "Tolerated", "Natural affinity"],
	"empty":  "—",
}

const LANG_EN: String = "en"

# ── API ───────────────────────────────────────────────────────────────────────

static func text(lang: String) -> Dictionary:
	return TEXT_EN if lang == LANG_EN else TEXT_ES

static func empty_text(lang: String) -> String:
	return String(text(lang)["empty"])

static func label(row: String, lang: String) -> String:
	return String(text(lang)["labels"].get(row, row))

# Valor de cada fila. `compat` sale aparte porque además tiñe la fila.
static func bonus_values(char_class: String, faction: String, lang: String) -> Dictionary:
	return {
		"attack":   attack_type_text(char_class, lang),
		"affinity": class_affinity_text(char_class, lang),
		"faction":  faction_bonus_text(faction, lang),
	}

static func compat_index(char_class: String, faction: String) -> int:
	return clampi(StatsSystem.is_compatible(char_class, faction), 0, COMPAT_COLORS.size() - 1)

static func compat_text(char_class: String, faction: String, lang: String) -> String:
	return String(text(lang)["compat"][compat_index(char_class, faction)])

static func attack_type_text(char_class: String, lang: String) -> String:
	var txt: Dictionary = text(lang)
	var atype: String   = StatsSystem.CLASSES.get(char_class, {}).get("attack_type", "")
	return String(txt["attack"].get(atype, txt["empty"]))

# Los AFFINITY_COUNT multiplicadores más altos de la clase. Empates: gana el
# primero en AFFINITY_KEYS, para que el orden no dependa del sort.
static func class_affinity_text(char_class: String, lang: String) -> String:
	var mult: Dictionary = StatsSystem.CLASSES.get(char_class, {})
	if mult.is_empty():
		return empty_text(lang)

	var picked: Array[String] = []
	for _i in AFFINITY_COUNT:
		var best: String  = ""
		var best_v: float = -INF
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
		parts.append("%s %s%s" % [STAT_ABBR[key], MULT_SIGN, fmt_mult(float(mult[key]))])
	return BONUS_SEP.join(parts)

static func faction_bonus_text(faction: String, lang: String) -> String:
	var f: Dictionary = StatsSystem.FACTIONS.get(faction, {})
	var parts: PackedStringArray = PackedStringArray()
	for key in FACTION_BONUS_KEYS:
		var v: int = int(f.get(key, 0))
		if v == 0:
			continue
		parts.append("%s%d %s" % ["+" if v > 0 else "", v, STAT_ABBR[key]])
	if parts.is_empty():
		return empty_text(lang)
	return BONUS_SEP.join(parts)

# 1.5 -> "1.5", 1.0 -> "1", 0.75 -> "0.75". Sin ceros de relleno.
static func fmt_mult(value: float) -> String:
	var s: String = "%.2f" % value
	while s.ends_with("0"):
		s = s.left(s.length() - 1)
	if s.ends_with("."):
		s = s.left(s.length() - 1)
	return s

# ── Muestras para dimensionar fuentes ─────────────────────────────────────────
# Todo lo que puede llegar a mostrar cada columna, para calcular el tamaño de
# fuente contra el peor caso en vez de contra la selección inicial.

static func label_samples(lang: String) -> Array[String]:
	var out: Array[String] = []
	for row in BONUS_ROWS:
		out.append(label(row, lang))
	return out

static func value_samples(classes: Array[String], factions: Array[String], lang: String) -> Array[String]:
	var out: Array[String] = []
	var txt: Dictionary = text(lang)
	for value in txt["attack"].values():
		out.append(String(value))
	for value in txt["compat"]:
		out.append(String(value))
	for char_class in classes:
		out.append(class_affinity_text(char_class, lang))
	for faction in factions:
		out.append(faction_bonus_text(faction, lang))
	return out
