extends RefCounted

# Catálogo de arte de personaje. Sin estado y sin nodos: cualquier sistema
# (creación de personaje, sprite del jugador, retratos) le pregunta qué arte
# existe DE VERDAD para una combinación raza/género, en vez de adivinar rutas.
#
# En el repo conviven dos sets que no son intercambiables:
#
#   MODE_PAPERDOLL — bodies/<raza>/<genero>/body_<raza>_<genero>_<angulo>.png
#       (cuerpo SIN cabeza, recorte ajustado) + heads/<raza>/<genero>/<head>/…
#       Se componen. Hoy solo existe para human/male y human/female.
#
#   MODE_BASE — <raza>/<genero>/base-<angulo>.png: figura completa (calva)
#       dibujada chica dentro de un lienzo de 1024x1024. Se usa recortada por
#       región (ver BASE_REGIONS): sin ese recorte el aspect-fit escala el
#       cuadrado entero y la figura queda diminuta. Hoy es lo único de elf.
#
# dwarf, orc, draconic y gnome NO tienen ninguna imagen: get_figure() devuelve
# un figure vacío y quien dibuja debe mostrar un placeholder explícito. Nunca
# caer en silencio al humano: la pantalla no puede mentirle al jugador.

# ── Ángulos ───────────────────────────────────────────────────────────────────
# En orden de rotación horaria: cada paso a la derecha avanza un índice.
const ANGLES: Array[String] = ["front", "profile-right", "back", "profile-left"]

const ANGLE_FRONT: String = "front"

# ── Modos de arte ─────────────────────────────────────────────────────────────
const MODE_PAPERDOLL: int = 0
const MODE_BASE:      int = 1

# Variante de cabeza implícita del set MODE_BASE (la figura ya la trae dibujada).
const HEAD_BASE: String = "base"

# El z-order de la cabeza depende del ÁNGULO. No hay una respuesta única:
#
#   front y perfiles → cabeza POR DELANTE. Los cuerpos traen un socket de cuello
#     pintado (un hueco oscuro en lo alto del torso) que hay que TAPAR. Por
#     detrás, ese hueco queda encima y se ve una banda negra entre la mandíbula y
#     los hombros: la cabeza parece flotar. Por delante, el cuello de la cabeza
#     llena el socket y el empalme se lee continuo.
#     Costo: el PNG de cabeza trae resto de recorte (halo claro) en su borde
#     inferior. Se compensa hundiendo la cabeza ~0.030 del alto del cuerpo de más
#     — ya incluido en PLACE_CHIN_Y — para que ese borde caiga bajo los hombros.
#
#   back → cabeza POR DETRÁS. De espalda no hay socket que tapar, y el borde
#     inferior del PNG de cabeza queda expuesto como un rectángulo gris de bordes
#     rectos sobre la nuca: no hay mandíbula ni sombra que lo disimule, y hundirlo
#     no ayuda porque el gris viaja con la cabeza. Por detrás, la nuca del cuerpo
#     lo esconde.
#
# PLACE_CHIN_Y asume que las cabezas pasaron por scripts/tools/fix_sprite_edges.py,
# que les desvanece el borde inferior. Si se reexporta una cabeza sin correr esa
# herramienta, el filo blanco del recorte vuelve a aparecer sobre la garganta.
#
# Verificado componiendo los sprites fuera del motor y mirando el empalme
# ampliado 3x, en los 4 ángulos por los 2 géneros de human.
const HEAD_BEHIND_ANGLES: Array[String] = ["back"]

static func head_behind(angle: String) -> bool:
	return angle in HEAD_BEHIND_ANGLES

# ── Sets disponibles ──────────────────────────────────────────────────────────
# Clave "<raza>_<genero>". Lo que no está acá, no tiene arte.
const SETS: Dictionary = {
	"human_male":   { "mode": MODE_PAPERDOLL, "heads": ["head-1", "head-2"] },
	"human_female": { "mode": MODE_PAPERDOLL, "heads": ["head-1"] },
	"elf_male":     { "mode": MODE_BASE,      "heads": [HEAD_BASE] },
	"elf_female":   { "mode": MODE_BASE,      "heads": [HEAD_BASE] },
}

# ── Rutas ─────────────────────────────────────────────────────────────────────
const BODY_PATH: String = "res://assets/images/characters/bodies/%s/%s/body_%s_%s_%s.png"
const HEAD_PATH: String = "res://assets/images/characters/heads/%s/%s/%s/head_%s_%s_%s_%s.png"
const BASE_PATH: String = "res://assets/images/characters/%s/%s/base-%s.png"

# ── Regiones de recorte ───────────────────────────────────────────────────────
# Medidas sobre el arte con umbral de alfa > 32 (los PNG traen polvo de alfa
# casi cero en los bordes: un get_used_rect() en runtime devolvería el lienzo
# entero). Si se reexporta un asset hay que volver a medir su entrada.

# Los cuerpos vienen recortados ajustados; la región solo saca el borde muerto.
const BODY_REGIONS: Dictionary = {
	"human_male_front":         Rect2i(0, 0, 342, 685),
	"human_male_profile-right": Rect2i(4, 1, 169, 696),
	"human_male_back":          Rect2i(2, 2, 345, 686),
	"human_male_profile-left":  Rect2i(2, 1, 169, 696),
	"human_female_front":         Rect2i(0, 0, 275, 624),
	"human_female_profile-right": Rect2i(0, 0, 188, 635),
	"human_female_back":          Rect2i(0, 0, 273, 629),
	"human_female_profile-left":  Rect2i(2, 0, 188, 629),
}

# Las cabezas sí traen padding grande y desparejo entre ángulos del mismo set
# (head-2 front vive en 1024x1024 y head-2 back en 539x578).
const HEAD_REGIONS: Dictionary = {
	"human_male_head-1_front":         Rect2i(0, 2, 371, 441),
	"human_male_head-1_profile-right": Rect2i(0, 0, 414, 446),
	"human_male_head-1_back":          Rect2i(2, 2, 389, 420),
	"human_male_head-1_profile-left":  Rect2i(1, 0, 414, 446),
	"human_male_head-2_front":         Rect2i(40, 4, 930, 998),
	"human_male_head-2_profile-right": Rect2i(4, 2, 877, 909),
	"human_male_head-2_back":          Rect2i(0, 0, 538, 578),
	"human_male_head-2_profile-left":  Rect2i(0, 2, 877, 909),
	"human_female_head-1_front":         Rect2i(0, 0, 518, 632),
	"human_female_head-1_profile-right": Rect2i(2, 0, 515, 634),
	"human_female_head-1_back":          Rect2i(2, 0, 514, 655),
	"human_female_head-1_profile-left":  Rect2i(0, 0, 515, 634),
}

# La figura completa dentro del lienzo de 1024x1024.
const BASE_REGIONS: Dictionary = {
	"elf_male_front":         Rect2i(285, 84, 437, 809),
	"elf_male_profile-right": Rect2i(350, 85, 320, 805),
	"elf_male_back":          Rect2i(305, 84, 409, 801),
	"elf_male_profile-left":  Rect2i(354, 85, 320, 805),
	"elf_female_front":         Rect2i(322, 68, 374, 820),
	"elf_female_profile-right": Rect2i(328, 89, 354, 803),
	"elf_female_back":          Rect2i(288, 89, 435, 801),
	"elf_female_profile-left":  Rect2i(342, 89, 354, 803),
}

# ── Calce cabeza/cuerpo ───────────────────────────────────────────────────────
# Los PNG no traen punto de anclaje, así que el calce se deduce del recorte y se
# ajustó mirando el render, no calculando. Cada entrada es un Vector3 con tres
# fracciones del rect del CUERPO:
#   x = alto de la cabeza / alto del cuerpo
#   y = centro horizontal de la cabeza / ancho del cuerpo (sigue al cuello:
#       el cuello se corre según el ángulo, por eso no es 0.5 fijo)
#   z = borde inferior de la cabeza / alto del cuerpo (positivo = hunde la
#       cabeza en el torso; es lo que esconde el borde sucio del PNG)
const PLACE_HEIGHT:   int = 0
const PLACE_CENTER_X: int = 1
const PLACE_CHIN_Y:   int = 2

const HEAD_PLACEMENT: Dictionary = {
	"human_male_head-1": {
		"front":         Vector3(0.335, 0.503, 0.075),
		"profile-right": Vector3(0.335, 0.455, 0.085),
		"back":          Vector3(0.335, 0.501, 0.095),
		"profile-left":  Vector3(0.335, 0.545, 0.085),
	},
	"human_male_head-2": {
		"front":         Vector3(0.335, 0.503, 0.077),
		"profile-right": Vector3(0.335, 0.455, 0.091),
		"back":          Vector3(0.335, 0.501, 0.105),
		"profile-left":  Vector3(0.335, 0.545, 0.091),
	},
	"human_female_head-1": {
		"front":         Vector3(0.330, 0.505, 0.107),
		"profile-right": Vector3(0.330, 0.460, 0.107),
		"back":          Vector3(0.330, 0.512, 0.115),
		"profile-left":  Vector3(0.330, 0.548, 0.107),
	},
}

# ── API ───────────────────────────────────────────────────────────────────────

static func set_key(race: String, gender: String) -> String:
	return "%s_%s" % [race, gender]

static func has_art(race: String, gender: String) -> bool:
	return SETS.has(set_key(race, gender))

# Variantes de cabeza reales de la combinación. Vacío = no hay arte.
static func heads_for(race: String, gender: String) -> Array[String]:
	var out: Array[String] = []
	var conf: Dictionary = SETS.get(set_key(race, gender), {})
	for head in conf.get("heads", []):
		out.append(String(head))
	return out

static func next_angle(angle_idx: int, delta: int) -> int:
	return wrapi(angle_idx + delta, 0, ANGLES.size())

# Devuelve cómo dibujar la figura, en un espacio propio cuyo origen es la
# esquina superior izquierda del conjunto cuerpo+cabeza:
#   { "size": Vector2, "body_tex": Texture2D, "body_rect": Rect2,
#     "head_tex": Texture2D, "head_rect": Rect2 }
# "size" en Vector2.ZERO significa que no hay arte para la combinación.
static func get_figure(race: String, gender: String, head: String, angle: String) -> Dictionary:
	var empty: Dictionary = {
		"size": Vector2.ZERO, "body_tex": null, "body_rect": Rect2(),
		"head_tex": null, "head_rect": Rect2(),
	}
	var key: String = set_key(race, gender)
	var conf: Dictionary = SETS.get(key, {})
	if conf.is_empty() or not ANGLES.has(angle):
		return empty

	if int(conf["mode"]) == MODE_BASE:
		var base_tex: Texture2D = _atlas(
			BASE_PATH % [race, gender, angle],
			BASE_REGIONS.get("%s_%s" % [key, angle], Rect2i()))
		if base_tex == null:
			return empty
		var base_size: Vector2 = base_tex.get_size()
		return {
			"size": base_size, "body_tex": base_tex, "body_rect": Rect2(Vector2.ZERO, base_size),
			"head_tex": null, "head_rect": Rect2(),
		}

	var body_tex: Texture2D = _atlas(
		BODY_PATH % [race, gender, race, gender, angle],
		BODY_REGIONS.get("%s_%s" % [key, angle], Rect2i()))
	if body_tex == null:
		return empty
	var body_size: Vector2 = body_tex.get_size()

	var head_key: String = "%s_%s" % [key, head]
	var head_tex: Texture2D = _atlas(
		HEAD_PATH % [race, gender, head, race, gender, head, angle],
		HEAD_REGIONS.get("%s_%s" % [head_key, angle], Rect2i()))
	var place: Vector3 = HEAD_PLACEMENT.get(head_key, {}).get(angle, Vector3.ZERO)
	if head_tex == null or place == Vector3.ZERO:
		# Cuerpo sin cabeza compatible: mejor mostrar solo el cuerpo que inventar.
		return {
			"size": body_size, "body_tex": body_tex, "body_rect": Rect2(Vector2.ZERO, body_size),
			"head_tex": null, "head_rect": Rect2(),
		}

	var head_src: Vector2 = head_tex.get_size()
	var head_h: float = place[PLACE_HEIGHT] * body_size.y
	var head_w: float = head_h * head_src.x / head_src.y
	var head_x: float = place[PLACE_CENTER_X] * body_size.x - head_w * 0.5
	var head_y: float = place[PLACE_CHIN_Y] * body_size.y - head_h

	# La cabeza puede sobresalir arriba y a los costados: el origen del espacio
	# de la figura es la esquina del conjunto, no la del cuerpo.
	var origin := Vector2(minf(0.0, head_x), minf(0.0, head_y))
	var extent := Vector2(maxf(body_size.x, head_x + head_w), maxf(body_size.y, head_y + head_h))

	return {
		"size": extent - origin,
		"body_tex": body_tex,
		"body_rect": Rect2(-origin, body_size),
		"head_tex": head_tex,
		"head_rect": Rect2(Vector2(head_x, head_y) - origin, Vector2(head_w, head_h)),
	}

# ── Interno ───────────────────────────────────────────────────────────────────

# Textura recortada a su región de contenido. Sin región válida devuelve la
# textura entera, que es exactamente el bug que este catálogo evita: si esto
# pasa, falta medir la entrada en *_REGIONS.
static func _atlas(path: String, region: Rect2i) -> Texture2D:
	if not ResourceLoader.exists(path):
		push_warning("CharacterAppearance: falta el asset %s" % path)
		return null
	var tex: Texture2D = load(path)
	if tex == null:
		return null
	if region.size.x <= 0 or region.size.y <= 0:
		push_warning("CharacterAppearance: sin región medida para %s" % path)
		return tex
	var atlas := AtlasTexture.new()
	atlas.atlas  = tex
	atlas.region = Rect2(region)
	return atlas
