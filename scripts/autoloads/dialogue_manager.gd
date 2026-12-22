extends Node

signal dialogue_started
signal dialogue_ended

# Flags persistentes del sistema narrativo
var flags: Dictionary = {
	"jeicok_talks":       0,      # conversaciones completadas con JEICOK
	"jeicok_quest_state": 0,      # 0=sin iniciar, 1=activa, 2=completada, 3=traición
	"jeicok_told_offer":  false,  # el jugador le contó a JEICOK sobre el soborno
	"varek_deal_taken":   false,  # aceptó el trato de Varek
	"varek_gold":         0,      # oro recibido de Varek
	"varek_alliance":     false,  # se alió con Varek (traicionó a JEICOK)
	"jeicok_dead":        false,  # mató a JEICOK
	"has_quince_armor":   false,  # tiene la armadura del XV
	"has_quince_mark":    false,  # tiene la Insignia del XV (camino leal)
	"bastion_fragments":  0,      # fragmentos del Acta de Fundación encontrados (max 15)
	# ── flags de quest "Las Cenizas que Quedan" ──────────────────────────────
	"varek_dead":                     false,  # Varek fue eliminado
	"jeicok_varek_discussion_done":   false,  # Jeicok ya procesó la muerte de Varek
	"varek_death_revealed_to_jeicok": false,  # el jugador le contó a Jeicok que Varek murió
	"jeicok_armor_recognized":        false,  # Jeicok ya reaccionó a la armadura
	"bring_quince_armor_to_jeicok":   false,  # Jeicok pidió que le traigan la armadura
	"quince_armor_unavailable":       false,  # armadura perdida / ya no está disponible
	"blessing_locked":                false,  # bendición no disponible en este path
	"varek_status_uncertain":         false,  # jugador dijo "no sé" sobre Varek
	"armor_blessed":                  false,  # armadura ya fue bendecida
	"jeicok_quest_rejected":          false,  # jugador rechazó la quest (puede volver)
	"varek_met_quest":                false,  # jugador ya escuchó el approach con quest activa
	"varek_offer_available":          false,  # conversación cerrada sin trato ni combate, oferta pendiente
	"varek_deal_refused":             false,  # rechazó explícitamente el trato (sin combate)
	"varek_quest_offer_refused":      false,  # rechazó el trato de Varek con quest activa (post-oferta)
	"varek_knows_jeicok_connection":  false,  # Varek confirmó que el jugador está ligado a Jeicok
	"knows_quince":                        false,  # el jugador sabe qué es el Quince
	"knows_jeicok_name":                   false,  # el jugador sabe el nombre de Jeicok
	"varek_dead_before_meeting_jeicok":    false,  # Varek murió antes del primer encuentro con Jeicok
	"vdbm_intro_deferred":                 false,  # jugador dijo "Déjalo" sin cerrar la discusión VDBM
	"demo_ending_shown":                   "",     # ID del cierre de demo mostrado ("A".."F2")
}

var _box: Node = null
var _active: bool = false

func _ready() -> void:
	call_deferred("_init_box")

func _init_box() -> void:
	var packed = load("res://scenes/ui/dialogue/dialogue_box.tscn")
	if packed:
		_box = packed.instantiate()
		get_tree().root.add_child(_box)

func is_active() -> bool:
	return _active

func get_flag(key: String) -> Variant:
	return flags.get(key)

func set_flag(key: String, value: Variant) -> void:
	flags[key] = value

func increment_flag(key: String) -> void:
	flags[key] = int(flags.get(key, 0)) + 1

func show_sequence(steps: Array) -> void:
	if _active or not _box:
		return
	_active = true
	dialogue_started.emit()
	_box.start(steps, _on_done)

func reset() -> void:
	flags = {
		"jeicok_talks":                   0,
		"jeicok_quest_state":             0,
		"jeicok_told_offer":              false,
		"varek_deal_taken":               false,
		"varek_gold":                     0,
		"varek_alliance":                 false,
		"jeicok_dead":                    false,
		"has_quince_armor":               false,
		"has_quince_mark":                false,
		"bastion_fragments":              0,
		"varek_dead":                     false,
		"jeicok_varek_discussion_done":   false,
		"varek_death_revealed_to_jeicok": false,
		"jeicok_armor_recognized":        false,
		"bring_quince_armor_to_jeicok":   false,
		"quince_armor_unavailable":       false,
		"blessing_locked":                false,
		"varek_status_uncertain":         false,
		"armor_blessed":                  false,
		"jeicok_quest_rejected":          false,
		"varek_met_quest":                    false,
		"varek_offer_available":              false,
		"varek_deal_refused":                 false,
		"varek_quest_offer_refused":          false,
		"varek_knows_jeicok_connection":      false,
		"knows_quince":                       false,
		"knows_jeicok_name":                  false,
		"varek_dead_before_meeting_jeicok":   false,
		"vdbm_intro_deferred":                false,
		"demo_ending_shown":                  "",
	}

func force_close() -> void:
	if not _active:
		return
	_active = false
	if _box:
		_box.force_close()

func _on_done() -> void:
	_active = false
	dialogue_ended.emit()
