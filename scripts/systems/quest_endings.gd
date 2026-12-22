extends RefCounted

# Catálogo de cierres de la demo M1 ("Las Cenizas que Quedan").
# Sin nodos y sin estado: EndingScreen y GameManager consultan acá los textos
# y las reglas de disparo para cada uno de los 7 caminos (A, B, C, D, E, F1, F2).
#
# Regla narrativa: ningún epílogo le dice al jugador quién tuvo razón.

const LANG_EN: String = "en"

const UI_TEXT: Dictionary = {
	"es": {
		"header":       "LAS CENIZAS QUE QUEDAN — FIN DE LA DEMO",
		"footer":       "Gracias por jugar el prototipo de Legacy of Ashes.",
		"btn_continue": "Seguir explorando",
		"btn_menu":     "Volver al Menú",
	},
	"en": {
		"header":       "THE ASHES THAT REMAIN — END OF DEMO",
		"footer":       "Thank you for playing the Legacy of Ashes prototype.",
		"btn_continue": "Keep Exploring",
		"btn_menu":     "Back to Menu",
	},
}

const ENDINGS: Dictionary = {
	"A": {
		"es": {
			"title":    "Lo que queda en pie",
			"subtitle": "Camino A · Leal",
			"body":     "Varek Mourne ya no vigila el norte. Llevas el blanco del XV sobre el pecho y la palabra de un anciano que aún cree en su casa. Las cenizas caen más despacio sobre Valdrek, aunque nadie recuerda quién encendió el primer fuego.",
		},
		"en": {
			"title":    "What Remains Standing",
			"subtitle": "Path A · Loyal",
			"body":     "Varek Mourne no longer watches the north. You wear the white of the XV across your chest and the word of an old man who still believes in his house. The ashes fall slower over Valdrek, though no one remembers who lit the first fire.",
		},
	},
	"B": {
		"es": {
			"title":    "El precio exacto",
			"subtitle": "Camino B · Traición",
			"body":     "Jeicok cayó sin levantar la voz. El oro pesa en tu bolsa y el rojo de la armadura ya no pertenece a ninguna casa. Varek cumplió su palabra; ninguno de los dos volvió a pronunciar el nombre del Quince.",
		},
		"en": {
			"title":    "The Exact Price",
			"subtitle": "Path B · Betrayal",
			"body":     "Jeicok fell without raising his voice. The gold sits heavy in your pouch, and the red of the armor belongs to no house anymore. Varek kept his word; neither of you spoke the name of the XV again.",
		},
	},
	"C": {
		"es": {
			"title":    "Dos juramentos rotos",
			"subtitle": "Camino C · Doble traición",
			"body":     "Tomaste el oro del exiliado y volviste con su silencio. Jeicok bendijo el acero sin preguntar qué prometiste en el campamento. A veces la lealtad se parece demasiado a llegar último a la traición.",
		},
		"en": {
			"title":    "Two Broken Oaths",
			"subtitle": "Path C · Double Betrayal",
			"body":     "You took the exile's gold and returned with his silence. Jeicok blessed the steel without asking what you promised at the camp. Sometimes loyalty looks too much like arriving last to betrayal.",
		},
	},
	"D": {
		"es": {
			"title":    "La verdad a medias",
			"subtitle": "Camino D · Transparencia",
			"body":     "Le hablaste del soborno antes de cerrar la herida. Jeicok aceptó el gesto y Varek murió sabiendo que nadie en Valdrek olvida de verdad. Elegiste de qué lado quedarte, pero no qué parte de la historia era cierta.",
		},
		"en": {
			"title":    "A Half-Spoken Truth",
			"subtitle": "Path D · Transparency",
			"body":     "You spoke of the bribe before closing the wound. Jeicok accepted the gesture, and Varek died knowing no one in Valdrek truly forgets. You chose where to stand, not which half of the story was true.",
		},
	},
	"E": {
		"es": {
			"title":    "Cenizas sin dueño",
			"subtitle": "Camino E · Caos",
			"body":     "Ni el anciano ni el exiliado quedan para contar su versión. La Casa del XV guarda silencio al sur y el campamento del norte arde solo. Cuando ya no hay a quién rendir cuentas, solo queda el peso de haber elegido.",
		},
		"en": {
			"title":    "Ownerless Ashes",
			"subtitle": "Path E · Chaos",
			"body":     "Neither the old man nor the exile remains to tell his side. The House of the XV stands silent to the south, and the northern camp burns alone. When no one is left to answer to, only the weight of having chosen remains.",
		},
	},
	"F1": {
		"es": {
			"title":    "Llegar tarde a la historia",
			"subtitle": "Camino F1 · Sin juramento",
			"body":     "Entraste al conflicto sin que nadie te lo pidiera y trajiste de vuelta unos colores que casi nadie recuerda. Jeicok reconoció en ti algo del pasado del XV. Quizá cerraste una deuda ajena; quizá heredaste una propia.",
		},
		"en": {
			"title":    "Arriving Late to the Story",
			"subtitle": "Path F1 · Unbound",
			"body":     "You stepped into a feud no one asked you to fight and brought back colors almost no one remembers. Jeicok saw something of the XV's past in you. Perhaps you closed someone else's debt; perhaps you inherited your own.",
		},
	},
	"F2": {
		"es": {
			"title":    "El círculo abierto",
			"subtitle": "Camino F2 · Sin respuesta",
			"body":     "El hombre del norte ya no está y el pasado que cargaba no regresó a la plaza. Jeicok asintió como quien ya esperaba un final sin respuestas limpias. En Valdrek, algunas historias no terminan: simplemente dejan de arder.",
		},
		"en": {
			"title":    "The Unclosed Circle",
			"subtitle": "Path F2 · Unanswered",
			"body":     "The man in the north is gone, and the past he carried never returned to the square. Jeicok nodded like someone who already expected an ending without clean answers. In Valdrek, some stories do not end—they simply stop burning.",
		},
	},
}

static func is_valid_path(path_id: String) -> bool:
	return ENDINGS.has(path_id)

# Un cierre solo se muestra una vez, salvo la escalada legítima B → E
# (si tras cobrar a Varek el jugador decide seguir explorando y matarlo también).
static func should_show(path_id: String, already_shown: String) -> bool:
	if not is_valid_path(path_id):
		return false
	if already_shown.is_empty():
		return true
	return already_shown == "B" and path_id == "E"

static func get_ending(path_id: String, lang: String) -> Dictionary:
	var locale: String = LANG_EN if lang == LANG_EN else "es"
	var entry: Dictionary = ENDINGS.get(path_id, ENDINGS["A"]).get(locale, {})
	var ui: Dictionary = UI_TEXT.get(locale, UI_TEXT["es"])
	return {
		"id":           path_id,
		"header":       String(ui.get("header", "")),
		"title":        String(entry.get("title", "")),
		"body":         String(entry.get("body", "")),
		"subtitle":     String(entry.get("subtitle", "")),
		"footer":       String(ui.get("footer", "")),
		"btn_continue": String(ui.get("btn_continue", "")),
		"btn_menu":     String(ui.get("btn_menu", "")),
	}
