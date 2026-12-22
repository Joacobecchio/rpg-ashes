extends "res://scenes/entities/npc/npc_base.gd"

const SPEED := 40.0

const WAYPOINTS := [
	Vector2(1120, 5600),  # oeste plaza  (tile 35,175)
	Vector2(1440, 5600),  # este plaza   (tile 45,175)
	Vector2(1280, 5408),  # norte-Quince (tile 40,169) — pausa larga
	Vector2(1280, 5728),  # sur plaza    (tile 40,179)
]

var _waypoint_idx: int   = 0
var _wait_timer:   float = 0.0
var _waiting:      bool  = true
var hp:            int   = 80
var _pending_ending_path: String = ""

func _on_ready_npc() -> void:
	if DialogueManager.get_flag("jeicok_dead"):
		remove_from_group("npc")
		set_physics_process(false)
		set_process_unhandled_input(false)
		visible = false
		queue_free()
		return
	_build_visual()
	_waypoint_idx = randi() % WAYPOINTS.size()
	global_position = WAYPOINTS[_waypoint_idx]

func _build_visual() -> void:
	const IDLE_PATH := "res://assets/images/tilesets/epic-rpg/village/Epic RPG World - The Village V2.1/NPCs/old wise wizard/old_wizard-idle.png"
	const FRAME_W   := 160
	const FRAME_H   := 160
	const N_FRAMES  := 10

	var sprite := AnimatedSprite2D.new()
	sprite.position = Vector2(-12, -5)
	sprite.scale    = Vector2(1.5, 1.5)

	var frames := SpriteFrames.new()
	var idle_tex := load(IDLE_PATH) as Texture2D
	if idle_tex:
		frames.add_animation("idle")
		frames.set_animation_loop("idle", true)
		frames.set_animation_speed("idle", 8.0)
		for i in N_FRAMES:
			var a := AtlasTexture.new()
			a.atlas  = idle_tex
			a.region = Rect2(i * FRAME_W, 0, FRAME_W, FRAME_H)
			frames.add_frame("idle", a)

	sprite.sprite_frames = frames
	sprite.play("idle")
	add_child(sprite)

func _on_physics_npc(delta: float) -> void:
	if DialogueManager.get_flag("varek_deal_taken") and not is_in_group("enemy"):
		add_to_group("enemy")
	if _player_near:
		velocity = Vector2.ZERO
		return

	if _waiting:
		_wait_timer -= delta
		if _wait_timer <= 0.0:
			_waiting = false
			_waypoint_idx = (_waypoint_idx + 1) % WAYPOINTS.size()
		return

	var target: Vector2 = WAYPOINTS[_waypoint_idx]
	var dist: float     = global_position.distance_to(target)
	if dist < 6.0:
		velocity    = Vector2.ZERO
		_waiting    = true
		_wait_timer = randf_range(8.0, 14.0) if _waypoint_idx == 2 else randf_range(2.5, 5.0)
	else:
		velocity = (target - global_position).normalized() * SPEED
	move_and_slide()

# ── Traición ──────────────────────────────────────────────────────────────────

func take_damage(amount: int, _is_crit: bool = false, _knockback_dir: Vector2 = Vector2.ZERO) -> void:
	if hp <= 0:
		return
	hp = maxi(0, hp - amount)
	AudioManager.play_sfx("crit" if _is_crit else "hit")
	GameManager.trigger_hitstop()
	if hp == 0:
		_on_betrayal_death()

func _on_betrayal_death() -> void:
	DialogueManager.set_flag("jeicok_dead", true)
	remove_from_group("enemy")
	remove_from_group("npc")
	set_physics_process(false)
	var es: bool = I18nManager.get_language() == "es"
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Cuida… quién decides convertirte."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Be careful… who you choose to become."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(func(): queue_free(), CONNECT_ONE_SHOT)

# ── Helpers ───────────────────────────────────────────────────────────────────

func _has_base_armor() -> bool:
	return InventorySystem.bag.has("quince_armor") \
		or InventorySystem.equipped.get("chest") == "quince_armor"

func _has_base_armor_equipped() -> bool:
	return InventorySystem.equipped.get("chest") == "quince_armor"

func _has_base_armor_in_bag() -> bool:
	return InventorySystem.bag.has("quince_armor")

func _has_base_armor_accessible() -> bool:
	return _has_base_armor_equipped() or _has_base_armor_in_bag()

# ── Dispatcher principal ──────────────────────────────────────────────────────

func _on_interact() -> void:
	DialogueManager.increment_flag("jeicok_talks")
	DialogueManager.show_sequence(_get_dialogue())

func _get_dialogue() -> Array:
	var es:                   bool = I18nManager.get_language() == "es"
	var varek_dead:           bool = DialogueManager.get_flag("varek_dead")
	var discussion_done:      bool = DialogueManager.get_flag("jeicok_varek_discussion_done")
	var has_armor:            bool = _has_base_armor()
	var armor_recognized:     bool = DialogueManager.get_flag("jeicok_armor_recognized")
	var bring_armor:          bool = DialogueManager.get_flag("bring_quince_armor_to_jeicok")
	var quest:                int  = int(DialogueManager.get_flag("jeicok_quest_state"))
	var uncertain:            bool = DialogueManager.get_flag("varek_status_uncertain")
	var told_offer:           bool = DialogueManager.get_flag("jeicok_told_offer")
	var deal_taken:           bool = DialogueManager.get_flag("varek_deal_taken")
	var varek_before_meeting: bool = DialogueManager.get_flag("varek_dead_before_meeting_jeicok")

	# VDBM: post-quest (con o sin bendición)
	if varek_before_meeting and quest == 2:
		return _dlg_post_vdbm(es)
	# VDBM: retorno con armadura pendiente
	if varek_before_meeting and bring_armor and not DialogueManager.get_flag("armor_blessed"):
		return _dlg_vdbm_return_for_armor(es)
	# VDBM: primer encuentro y seguimientos (discussion aún no cerrada)
	if varek_before_meeting and not discussion_done:
		if DialogueManager.get_flag("vdbm_intro_deferred"):
			return _dlg_vdbm_return_unresolved(es)
		elif _has_base_armor_equipped():
			return _dlg_vdbm_first_meeting_wearing_armor(es)
		else:
			return _dlg_vdbm_first_meeting_no_visible_armor(es)
	# VDBM: fallback defensivo para estado interrumpido
	if varek_before_meeting and discussion_done and quest == 0:
		return _dlg_vdbm_fallback_pending(es)
	# F1: Jeicok ve la armadura por primera vez (sin quest previa)
	if has_armor and varek_dead and not armor_recognized and not discussion_done and quest == 0:
		return _dlg_f1_sees_armor(es)
	# Traer armadura tarde (F2 path — Jeicok lo pidió)
	if bring_armor and has_armor and not armor_recognized:
		return _dlg_bring_armor_late(es)
	# Seguimiento: jugador dijo "no sé" sobre Varek
	if uncertain:
		return _dlg_varek_uncertain_followup(es)
	# Retornos de path A / C / D
	if quest == 1 and varek_dead and not discussion_done:
		if told_offer and deal_taken:
			return _dlg_path_d_return(es)
		elif deal_taken:
			return _dlg_path_c_return(es)
		else:
			return _dlg_path_a_return(es)
	match quest:
		2: return _dlg_post_quest(es)
		1: return _dlg_quest_active(es)
		_: return _dlg_base(es)

# ── Estado base (quest no iniciada) ──────────────────────────────────────────

func _dlg_base(es: bool) -> Array:
	var talks:           int  = DialogueManager.get_flag("jeicok_talks")
	var varek_dead:      bool = DialogueManager.get_flag("varek_dead")
	var discussion_done: bool = DialogueManager.get_flag("jeicok_varek_discussion_done")
	var quest_rejected:  bool = DialogueManager.get_flag("jeicok_quest_rejected")

	if quest_rejected:
		DialogueManager.set_flag("jeicok_quest_rejected", false)
		return _dlg_return_after_reject(es)
	if varek_dead and not discussion_done:
		return _dlg_f2_encounter(es)
	if talks == 1:
		return _dlg_first_encounter(es)
	if talks >= 4:
		return _dlg_quest_ready(es)
	return _dlg_casual(es, talks)

# ── Primer encuentro ──────────────────────────────────────────────────────────

func _dlg_first_encounter(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Las cenizas están más tranquilas hoy."},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "The ashes are quieter today."},
	]
	var choices_es: Array = [
		{"label": "¿Eso significa algo?",        "on_select": _f1e_meaning.bind(es)},
		{"label": "¿Siempre cae ceniza aquí?",   "on_select": _f1e_always_ash.bind(es)},
		{"label": "...",                          "on_select": _f1e_silence.bind(es)},
		{"label": "No vine a hablar del clima.",  "on_select": _f1e_direct.bind(es)},
	]
	var choices_en: Array = [
		{"label": "Does that mean something?",   "on_select": _f1e_meaning.bind(es)},
		{"label": "Does ash always fall here?",  "on_select": _f1e_always_ash.bind(es)},
		{"label": "...",                          "on_select": _f1e_silence.bind(es)},
		{"label": "I didn't come to talk about the weather.", "on_select": _f1e_direct.bind(es)},
	]
	steps_es[0]["choices"] = choices_es
	steps_en[0]["choices"] = choices_en
	return steps_es if es else steps_en

func _f1e_meaning(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Significa que por unas horas… la gente cree que el mundo puede descansar."},
		{"speaker": "JEICOK", "text": "No eres de Valdrek.", "choices": [
			{"label": "¿Y tú sí?",               "on_select": _f1e_are_you.bind(es)},
			{"label": "No. Solo estoy de paso.", "on_select": _f1e_passing.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "It means that for a few hours… people believe the world can rest."},
		{"speaker": "JEICOK", "text": "You're not from Valdrek.", "choices": [
			{"label": "And you are?",            "on_select": _f1e_are_you.bind(es)},
			{"label": "No. Just passing through.", "on_select": _f1e_passing.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1e_always_ash(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Desde antes de que muchos nacieran."},
		{"speaker": "JEICOK", "text": "Ya nadie le presta atención. Supongo que así es como termina el miedo. Se vuelve paisaje."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Since before most people here were born."},
		{"speaker": "JEICOK", "text": "Nobody notices it anymore. I suppose that's how fear ends. It becomes scenery."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1e_silence(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(te observa un momento sin hablar)"},
		{"speaker": "JEICOK", "text": "No está mal eso. Hay gente que habla demasiado pronto."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(watches you for a moment without speaking)"},
		{"speaker": "JEICOK", "text": "That's not a bad thing. Some people speak too soon."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1e_direct(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Entonces quizá viniste porque todavía buscas algo."},
		{"speaker": "JEICOK", "text": "(pausa) No pasa nada. Todos llegan buscando algo distinto.", "choices": [
			{"label": "¿Y tú qué buscas?",      "on_select": _f1e_are_you.bind(es)},
			{"label": "Nada. Solo miraba.",      "on_select": Callable()},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Then maybe you came because you're still looking for something."},
		{"speaker": "JEICOK", "text": "(pause) That's fine. Everyone arrives looking for something different.", "choices": [
			{"label": "And what are you looking for?", "on_select": _f1e_are_you.bind(es)},
			{"label": "Nothing. Just passing by.",     "on_select": Callable()},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1e_are_you(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(pausa) Lo tuve."},
		{"speaker": "JEICOK", "text": "Un lugar al que pertenecía. La Casa del Quince.", "choices": [
			{"label": "¿Siguen existiendo?",     "on_select": _f1e_still_exist.bind(es)},
			{"label": "¿Otra orden más?",        "on_select": _f1e_just_another.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(pause) I did."},
		{"speaker": "JEICOK", "text": "A place I belonged to. The House of the XV.", "choices": [
			{"label": "Do they still exist?",    "on_select": _f1e_still_exist.bind(es)},
			{"label": "Just another order?",     "on_select": _f1e_just_another.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1e_passing(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "La mayoría que pasa por aquí también lo dice."},
		{"speaker": "JEICOK", "text": "Algunos se quedan igual. El mundo tiene maneras de retenerte."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Most people who come through here say the same thing."},
		{"speaker": "JEICOK", "text": "Some stay anyway. The world has ways of holding on to you."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1e_still_exist(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Mientras quede gente dispuesta a quedarse… sí."},
		{"speaker": "JEICOK", "text": "Las órdenes viven de juramentos. Las casas viven de personas."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "As long as there are people willing to stay… yes."},
		{"speaker": "JEICOK", "text": "Orders survive on oaths. Houses survive on people."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1e_just_another(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "No. Las órdenes viven de juramentos. Las casas viven de personas."},
		{"speaker": "JEICOK", "text": "Una orden te expulsa si rompes la regla. Una casa te pregunta por qué."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "No. Orders survive on oaths. Houses survive on people."},
		{"speaker": "JEICOK", "text": "An order casts you out if you break the rule. A house asks you why."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# ── Conversaciones casuales (2da / 3ra visita) ────────────────────────────────

func _dlg_casual(es: bool, talks: int) -> Array:
	var phrases_es := [
		"Las mejores moradas se construyen con la gente que elige quedarse.",
		"No hace falta comprenderlo todo para seguir el camino.",
		"Mientras haya gente que cuide a los suyos, todavía vale la pena luchar.",
	]
	var phrases_en := [
		"The best homes are built by the people who choose to stay.",
		"You don't need to understand everything to keep walking.",
		"As long as there are people looking after their own, it's still worth fighting.",
	]
	var phrases: Array = phrases_es if es else phrases_en
	var idx: int = mini(talks - 1, phrases.size() - 1)
	return [{"speaker": "JEICOK", "text": phrases[idx]}]

# ── Quest lista (4ta+ visita) ─────────────────────────────────────────────────

func _dlg_quest_ready(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Hay algo que llevo conmigo desde hace tiempo.", "choices": [
			{"label": "Cuéntame.",         "on_select": _start_quest_intro.bind(es)},
			{"label": "Ahora no.",         "on_select": Callable()},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "There's something I've been carrying for a long time.", "choices": [
			{"label": "Tell me.",          "on_select": _start_quest_intro.bind(es)},
			{"label": "Not now.",          "on_select": Callable()},
		]},
	]
	return steps_es if es else steps_en

func _dlg_return_after_reject(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Pensé que no volvería a verte.", "choices": [
			{"label": "Cambié de idea.",          "on_select": _start_quest_intro.bind(es)},
			{"label": "Todavía estoy pensando.",  "on_select": Callable()},
			{"label": "Solo vine a escuchar.",    "on_select": Callable()},
			{"label": "...",                      "on_select": Callable()},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "I thought I wouldn't see you again.", "choices": [
			{"label": "I changed my mind.",       "on_select": _start_quest_intro.bind(es)},
			{"label": "Still thinking about it.", "on_select": Callable()},
			{"label": "Just came to listen.",     "on_select": Callable()},
			{"label": "...",                      "on_select": Callable()},
		]},
	]
	return steps_es if es else steps_en

# ── Inicio de quest ───────────────────────────────────────────────────────────

func _start_quest_intro(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Hay alguien al norte. Varek Mourne."},
		{"speaker": "JEICOK", "text": "Fue parte del Quince. Hasta que eligió irse. Y no se fue solo."},
		{"speaker": "JEICOK", "text": "Nunca pude cerrar ese círculo.", "choices": [
			{"label": "Iré.",                          "on_select": _accept_quest.bind(es)},
			{"label": "Depende de la recompensa.",     "on_select": _quest_pay_question.bind(es)},
			{"label": "No me interesa.",               "on_select": _reject_quest.bind(es)},
			{"label": "Necesito tiempo.",              "on_select": _quest_need_time.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "There's someone to the north. Varek Mourne."},
		{"speaker": "JEICOK", "text": "He was part of the XV. Until he chose to leave. And he didn't leave alone."},
		{"speaker": "JEICOK", "text": "I was never able to close that circle.", "choices": [
			{"label": "I'll go.",                      "on_select": _accept_quest.bind(es)},
			{"label": "Depends on the reward.",        "on_select": _quest_pay_question.bind(es)},
			{"label": "Not interested.",               "on_select": _reject_quest.bind(es)},
			{"label": "I need time.",                  "on_select": _quest_need_time.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _accept_quest(es: bool) -> void:
	DialogueManager.set_flag("jeicok_quest_state", 1)
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Lo último que supe, estaba al norte. Tiene su propia guardia ahora."},
		{"speaker": "JEICOK", "text": "No quiero que lo mates. Quiero entender si todavía queda algo de él."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Last I heard, he was to the north. He has his own people now."},
		{"speaker": "JEICOK", "text": "I don't want you to kill him. I want to understand if there's anything left of him."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _quest_pay_question(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Monedas puedo conseguir. Lo difícil es encontrar gente que todavía cumpla su palabra.", "choices": [
			{"label": "Está bien. Iré.",     "on_select": _accept_quest.bind(es)},
			{"label": "No es suficiente.",   "on_select": _reject_quest.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Coin I can find. What's hard is finding someone who still keeps their word.", "choices": [
			{"label": "Fine. I'll go.",      "on_select": _accept_quest.bind(es)},
			{"label": "Not enough.",         "on_select": _reject_quest.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _reject_quest(es: bool) -> void:
	DialogueManager.set_flag("jeicok_quest_rejected", true)
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Está bien. No todo el mundo nació para cargar historias ajenas."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That's fine. Not everyone was born to carry other people's stories."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _quest_need_time(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "El norte lleva años esperando. Puede esperar un poco más."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "The north has been waiting for years. It can wait a little longer."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# ── Quest activa ──────────────────────────────────────────────────────────────

func _dlg_quest_active(es: bool) -> Array:
	if DialogueManager.get_flag("varek_deal_taken") and not DialogueManager.get_flag("jeicok_told_offer"):
		return _dlg_after_varek_deal(es)
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "¿Cómo avanza todo? No tienes que apresurarte.", "choices": [
			{"label": "Sigo con ello.",            "on_select": Callable()},
			{"label": "Necesito dejar la misión.", "on_select": _abandon_quest.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "How's it going? You don't have to rush.", "choices": [
			{"label": "I'm still on it.",     "on_select": Callable()},
			{"label": "I need to drop this.", "on_select": _abandon_quest.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _abandon_quest(es: bool) -> void:
	DialogueManager.set_flag("jeicok_quest_state", 0)
	DialogueManager.set_flag("jeicok_quest_rejected", true)
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Está bien."},
		{"speaker": "JEICOK", "text": "Si algún día cambias de idea, ya sabes dónde estoy."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That's alright."},
		{"speaker": "JEICOK", "text": "If you change your mind, you know where to find me."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _dlg_after_varek_deal(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "¿Encontraste algo al norte?", "choices": [
			{"label": "Varek me ofreció oro para matarte.", "on_select": _tell_varek_offer.bind(es)},
			{"label": "Vine a cumplir el trato.",           "on_select": _jeicok_betrayal_confrontation.bind(es)},
			{"label": "No encontré nada todavía.",         "on_select": Callable()},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "Did you find anything up north?", "choices": [
			{"label": "Varek offered me gold to kill you.", "on_select": _tell_varek_offer.bind(es)},
			{"label": "I came to finish the deal.",         "on_select": _jeicok_betrayal_confrontation.bind(es)},
			{"label": "Nothing yet.",                       "on_select": Callable()},
		]},
	]
	return steps_es if es else steps_en

func _jeicok_betrayal_confrontation(es: bool) -> void:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Entonces era esto.", "choices": [
			{"label": "Lo siento.",                  "on_select": _betray_sorry.bind(es)},
			{"label": "Necesito las monedas.",       "on_select": _betray_need_money.bind(es)},
			{"label": "El mundo funciona así.",      "on_select": _betray_world_works.bind(es)},
			{"label": "...",                          "on_select": _betray_silence.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "So this is it.", "choices": [
			{"label": "I'm sorry.",                  "on_select": _betray_sorry.bind(es)},
			{"label": "I need the coin.",            "on_select": _betray_need_money.bind(es)},
			{"label": "That's how the world works.", "on_select": _betray_world_works.bind(es)},
			{"label": "...",                          "on_select": _betray_silence.bind(es)},
		]},
	]
	DialogueManager.show_sequence(steps_es if es else steps_en)

func _betray_sorry(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "No."},
		{"speaker": "JEICOK", "text": "Todavía no."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "No."},
		{"speaker": "JEICOK", "text": "Not yet."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _betray_need_money(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Entonces espero que te alcancen."},
		{"speaker": "JEICOK", "text": "Hay cosas que cuestan más después de comprarlas."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Then I hope it's enough."},
		{"speaker": "JEICOK", "text": "Some things cost more after you buy them."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _betray_world_works(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "No."},
		{"speaker": "JEICOK", "text": "Así funciona la gente cuando deja de pelear por algo mejor."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "No."},
		{"speaker": "JEICOK", "text": "That's how people act when they stop fighting for something better."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _betray_silence(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Sí."},
		{"speaker": "JEICOK", "text": "A veces la vergüenza llega antes que la espada."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Yes."},
		{"speaker": "JEICOK", "text": "Sometimes shame arrives before the blade."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _tell_varek_offer(es: bool) -> void:
	DialogueManager.set_flag("jeicok_told_offer", true)
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "..."},
		{"speaker": "JEICOK", "text": "Sí."},
		{"speaker": "JEICOK", "text": "Guardátelo. En serio. Ese dinero lo ganaste."},
		{"speaker": "JEICOK", "text": "¿Varek pagando para eliminarme? Eso me dice que todavía le importa lo que somos."},
		{"speaker": "JEICOK", "text": "Quédate el oro. Y después termina esto."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "..."},
		{"speaker": "JEICOK", "text": "Yes."},
		{"speaker": "JEICOK", "text": "Keep it. Seriously. You earned that money."},
		{"speaker": "JEICOK", "text": "Varek paying to get rid of me? That tells me he still cares about what we are."},
		{"speaker": "JEICOK", "text": "Keep the gold. And then finish this."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# ── PATH A — regreso leal ─────────────────────────────────────────────────────

func _dlg_path_a_return(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "No veía esa armadura desde hace años.", "choices": [
			{"label": "Varek murió.",             "on_select": _path_a_varek_died.bind(es)},
			{"label": "Esto era suyo.",           "on_select": _path_a_was_his.bind(es)},
			{"label": "No fue fácil.",            "on_select": _path_a_not_easy.bind(es)},
			{"label": "¿Qué significa?",          "on_select": _path_a_meaning.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "I haven't seen that armor in years.", "choices": [
			{"label": "Varek is dead.",           "on_select": _path_a_varek_died.bind(es)},
			{"label": "It was his.",              "on_select": _path_a_was_his.bind(es)},
			{"label": "It wasn't easy.",          "on_select": _path_a_not_easy.bind(es)},
			{"label": "What does it mean?",       "on_select": _path_a_meaning.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _path_a_varek_died(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(silencio)"},
		{"speaker": "JEICOK", "text": "Era lo único que quedaba por hacer."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(silence)"},
		{"speaker": "JEICOK", "text": "It was the only thing left to do."},
	]
	_continue_to_path_a_blessing(lines_es if es else lines_en, es)

func _path_a_was_his(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Sí. Y antes de eso, era del Quince."},
		{"speaker": "JEICOK", "text": "Las cosas terminan volviendo a donde pertenecen."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Yes. And before that, it belonged to the XV."},
		{"speaker": "JEICOK", "text": "Things have a way of returning to where they belong."},
	]
	_continue_to_path_a_blessing(lines_es if es else lines_en, es)

func _path_a_not_easy(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Lo sé. Varek nunca fue fácil."},
		{"speaker": "JEICOK", "text": "Ese era el problema. Y también lo que lo hacía digno de algo mejor."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "I know. Varek was never easy."},
		{"speaker": "JEICOK", "text": "That was the problem. And also what made him worthy of something better."},
	]
	_continue_to_path_a_blessing(lines_es if es else lines_en, es)

func _path_a_meaning(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Que todavía queda algo del Quince en este mundo."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That there's still something of the XV left in this world."},
	]
	_continue_to_path_a_blessing(lines_es if es else lines_en, es)

func _continue_to_path_a_blessing(preamble: Array, es: bool) -> void:
	var blessing_es: Array = [
		{"speaker": "JEICOK", "text": "(pone la mano sobre la armadura)"},
		{"speaker": "JEICOK", "text": "Las casas no sobreviven por sus muros. Sobreviven por la gente que decide cargar con ellas."},
		{"speaker": "JEICOK", "text": "Pásate por la Casa del Quince cuando puedas. Te va a terminar gustando."},
	]
	var blessing_en: Array = [
		{"speaker": "JEICOK", "text": "(places a hand on the armor)"},
		{"speaker": "JEICOK", "text": "Houses don't survive by their walls. They survive by the people who choose to carry them."},
		{"speaker": "JEICOK", "text": "Stop by the House of the XV when you can. You'll end up liking it."},
	]
	var full: Array = preamble + (blessing_es if es else blessing_en)
	DialogueManager.set_flag("jeicok_varek_discussion_done", true)
	DialogueManager.set_flag("jeicok_quest_state", 2)
	_pending_ending_path = "A"
	DialogueManager.show_sequence(full)
	if not DialogueManager.dialogue_ended.is_connected(_give_blessed_armor):
		DialogueManager.dialogue_ended.connect(_give_blessed_armor, CONNECT_ONE_SHOT)

# ── PATH C — aceptó + traicionó a Varek ──────────────────────────────────────

func _dlg_path_c_return(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Varek nunca entregaba confianza gratis.", "choices": [
			{"label": "Intentó comprarme.",            "on_select": _path_c_tried_buy.bind(es)},
			{"label": "Acepté antes de matarlo.",      "on_select": _path_c_accepted_first.bind(es)},
			{"label": "No lo hizo.",                   "on_select": _path_c_didnt.bind(es)},
			{"label": "Ya no importa.",                "on_select": _path_c_doesnt_matter.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "Varek never gave trust for free.", "choices": [
			{"label": "He tried to buy me.",           "on_select": _path_c_tried_buy.bind(es)},
			{"label": "I accepted before I killed him.", "on_select": _path_c_accepted_first.bind(es)},
			{"label": "He didn't.",                    "on_select": _path_c_didnt.bind(es)},
			{"label": "It doesn't matter anymore.",    "on_select": _path_c_doesnt_matter.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _path_c_tried_buy(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "Y no funcionó. Eso dice mucho."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "And it didn't work. That says a lot."}]
	_continue_to_path_c_blessing(lines_es if es else lines_en, es)

func _path_c_accepted_first(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(te mira fijo, silencio)"},
		{"speaker": "JEICOK", "text": "Y aun así volviste.", "choices": [
			{"label": "Cambié de idea.",              "on_select": _path_c_changed_mind.bind(es)},
			{"label": "No me gustó lo que vi.",       "on_select": _path_c_didnt_like.bind(es)},
			{"label": "No iba a matar a un anciano.", "on_select": _path_c_no_old.bind(es)},
			{"label": "Las monedas no valían eso.",   "on_select": _path_c_not_worth.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(stares at you, silence)"},
		{"speaker": "JEICOK", "text": "And you still came back.", "choices": [
			{"label": "I changed my mind.",           "on_select": _path_c_changed_mind.bind(es)},
			{"label": "I didn't like what I saw.",    "on_select": _path_c_didnt_like.bind(es)},
			{"label": "I wasn't going to kill an old man.", "on_select": _path_c_no_old.bind(es)},
			{"label": "The coin wasn't worth it.",    "on_select": _path_c_not_worth.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _path_c_changed_mind(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "A veces con eso alcanza."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "Sometimes that's enough."}]
	_continue_to_path_c_blessing(lines_es if es else lines_en, es)

func _path_c_didnt_like(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "Bien. Eso también es una forma de decidir."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "Good. That's also a way of deciding."}]
	_continue_to_path_c_blessing(lines_es if es else lines_en, es)

func _path_c_no_old(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "(una sonrisa apenas) Gracias. Creo."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "(a faint smile) Thank you. I think."}]
	_continue_to_path_c_blessing(lines_es if es else lines_en, es)

func _path_c_not_worth(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "Hay cosas que el oro no puede comprar. Me alegra que lo hayas visto."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "There are things gold can't buy. I'm glad you saw that."}]
	_continue_to_path_c_blessing(lines_es if es else lines_en, es)

func _path_c_didnt(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "Entonces fue limpio. A su manera."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "Then it was clean. In its own way."}]
	_continue_to_path_c_blessing(lines_es if es else lines_en, es)

func _path_c_doesnt_matter(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "Tienes razón. Lo que importa es lo que decides hacer con lo que pasó."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "You're right. What matters is what you decide to do with what happened."}]
	_continue_to_path_c_blessing(lines_es if es else lines_en, es)

func _continue_to_path_c_blessing(preamble: Array, es: bool) -> void:
	var blessing_es: Array = [
		{"speaker": "JEICOK", "text": "(pone la mano sobre la armadura)"},
		{"speaker": "JEICOK", "text": "La mayoría cree que la lealtad nace limpia. Pero casi siempre nace después de una duda."},
		{"speaker": "JEICOK", "text": "La gracia del Quince es que entiende eso."},
		{"speaker": "JEICOK", "text": "Pásate cuando puedas."},
	]
	var blessing_en: Array = [
		{"speaker": "JEICOK", "text": "(places a hand on the armor)"},
		{"speaker": "JEICOK", "text": "Most people think loyalty is born clean. But almost always it's born after a doubt."},
		{"speaker": "JEICOK", "text": "The XV understands that."},
		{"speaker": "JEICOK", "text": "Stop by when you can."},
	]
	var full: Array = preamble + (blessing_es if es else blessing_en)
	DialogueManager.set_flag("jeicok_varek_discussion_done", true)
	DialogueManager.set_flag("jeicok_quest_state", 2)
	_pending_ending_path = "C"
	DialogueManager.show_sequence(full)
	if not DialogueManager.dialogue_ended.is_connected(_give_blessed_armor):
		DialogueManager.dialogue_ended.connect(_give_blessed_armor, CONNECT_ONE_SHOT)

# ── PATH D — aceptó + le contó a Jeicok ──────────────────────────────────────

func _dlg_path_d_return(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Entonces terminó.", "choices": [
			{"label": "Él te odiaba.",               "on_select": _path_d_hated.bind(es)},
			{"label": "No quise traicionarte.",      "on_select": _path_d_no_betray.bind(es)},
			{"label": "Entendí por qué estaba roto.", "on_select": _path_d_understood.bind(es)},
			{"label": "Aquí está tu problema resuelto.", "on_select": _path_d_done.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "Then it's over.", "choices": [
			{"label": "He hated you.",               "on_select": _path_d_hated.bind(es)},
			{"label": "I didn't want to betray you.", "on_select": _path_d_no_betray.bind(es)},
			{"label": "I understood why he was broken.", "on_select": _path_d_understood.bind(es)},
			{"label": "Your problem is solved.",     "on_select": _path_d_done.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _path_d_hated(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Lo sé. Llevaba años haciéndolo."},
		{"speaker": "JEICOK", "text": "Odiar a alguien tanto tiempo cansa. Ojalá hubiera encontrado otra salida."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "I know. He'd been doing it for years."},
		{"speaker": "JEICOK", "text": "Hating someone that long is exhausting. I wish he'd found another way out."},
	]
	_continue_to_path_d_blessing(lines_es if es else lines_en, es)

func _path_d_no_betray(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "Y no lo hiciste. Eso lo cambia todo."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "And you didn't. That changes everything."}]
	_continue_to_path_d_blessing(lines_es if es else lines_en, es)

func _path_d_understood(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(tarda un momento largo)"},
		{"speaker": "JEICOK", "text": "Yo también."},
		{"speaker": "JEICOK", "text": "(silencio)"},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(a long pause)"},
		{"speaker": "JEICOK", "text": "So did I."},
		{"speaker": "JEICOK", "text": "(silence)"},
	]
	_continue_to_path_d_blessing(lines_es if es else lines_en, es)

func _path_d_done(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(asiente, sin dramatismo)"},
		{"speaker": "JEICOK", "text": "Sí. Gracias."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(nods, no drama)"},
		{"speaker": "JEICOK", "text": "Yes. Thank you."},
	]
	_continue_to_path_d_blessing(lines_es if es else lines_en, es)

func _continue_to_path_d_blessing(preamble: Array, es: bool) -> void:
	var blessing_es: Array = [
		{"speaker": "JEICOK", "text": "(pone la mano sobre la armadura)"},
		{"speaker": "JEICOK", "text": "La lealtad no significa no dudar. Significa decidir quién quieres ser… después de hacerlo."},
		{"speaker": "JEICOK", "text": "Pásate por la Casa del Quince cuando puedas."},
	]
	var blessing_en: Array = [
		{"speaker": "JEICOK", "text": "(places a hand on the armor)"},
		{"speaker": "JEICOK", "text": "Loyalty doesn't mean not doubting. It means deciding who you want to be… after you do."},
		{"speaker": "JEICOK", "text": "Stop by the House of the XV when you can."},
	]
	var full: Array = preamble + (blessing_es if es else blessing_en)
	DialogueManager.set_flag("jeicok_varek_discussion_done", true)
	DialogueManager.set_flag("jeicok_quest_state", 2)
	_pending_ending_path = "D"
	DialogueManager.show_sequence(full)
	if not DialogueManager.dialogue_ended.is_connected(_give_blessed_armor):
		DialogueManager.dialogue_ended.connect(_give_blessed_armor, CONNECT_ONE_SHOT)

# ── PATH F1 — ve armadura equipada, sin discusión previa ─────────────────────

func _dlg_f1_sees_armor(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Ese rojo… ese blanco."},
		{"speaker": "JEICOK", "text": "Hace tiempo que no veía esos colores juntos así."},
		{"speaker": "JEICOK", "text": "¿Dónde encontraste eso?", "choices": [
			{"label": "En el norte.",                          "on_select": _f1_from_north.bind(es)},
			{"label": "Le pertenecía a un hombre llamado Varek.", "on_select": _f1_named_varek.bind(es)},
			{"label": "La tomé de un cadáver.",                "on_select": _f1_from_corpse.bind(es)},
			{"label": "¿La reconoces?",                        "on_select": _f1_recognize.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "That red… that white."},
		{"speaker": "JEICOK", "text": "It's been a while since I've seen those colors together like that."},
		{"speaker": "JEICOK", "text": "Where did you find that?", "choices": [
			{"label": "Up north.",                             "on_select": _f1_from_north.bind(es)},
			{"label": "It belonged to a man named Varek.",    "on_select": _f1_named_varek.bind(es)},
			{"label": "I took it from a corpse.",             "on_select": _f1_from_corpse.bind(es)},
			{"label": "Do you recognize it?",                 "on_select": _f1_recognize.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _f1_from_north(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "El norte."},
		{"speaker": "JEICOK", "text": "(baja la mirada) ¿Quién la tenía?", "choices": [
			{"label": "Un hombre llamado Varek.",   "on_select": _f1_named_varek_follow.bind(es)},
			{"label": "No pregunté el nombre.",     "on_select": _f1_didnt_ask.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "The north."},
		{"speaker": "JEICOK", "text": "(looks down) Who had it?", "choices": [
			{"label": "A man named Varek.",         "on_select": _f1_named_varek_follow.bind(es)},
			{"label": "I didn't ask.",              "on_select": _f1_didnt_ask.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1_named_varek(es: bool) -> void:
	_f1_named_varek_follow(es)

func _f1_named_varek_follow(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(baja la mirada) Entonces ya terminó."},
		{"speaker": "JEICOK", "text": "Él seguía esperando que fueras.", "choices": [
			{"label": "¿A quién elegiste?",         "on_select": _f1_chose_whom.bind(es)},
			{"label": "¿Por qué no fuiste tú?",     "on_select": _f1_why_not_you.bind(es)},
			{"label": "No sabía lo que hacía.",     "on_select": _f1_didnt_know.bind(es)},
			{"label": "Tú lo conocías.",             "on_select": _f1_you_knew_him.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(looks down) Then it's already over."},
		{"speaker": "JEICOK", "text": "He was still waiting for you to come.", "choices": [
			{"label": "Who did you choose?",        "on_select": _f1_chose_whom.bind(es)},
			{"label": "Why didn't you go?",         "on_select": _f1_why_not_you.bind(es)},
			{"label": "I didn't know what I was doing.", "on_select": _f1_didnt_know.bind(es)},
			{"label": "You knew him.",              "on_select": _f1_you_knew_him.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1_chose_whom(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(silencio largo)"},
		{"speaker": "JEICOK", "text": "¿A quién elegí?", "choices": [
			{"label": "A los que se quedaron.",     "on_select": _f1_chose_stayed.bind(es)},
			{"label": "A los niños.",               "on_select": _f1_chose_children.bind(es)},
			{"label": "No lo sé.",                  "on_select": _f1_chose_unsure.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(long silence)"},
		{"speaker": "JEICOK", "text": "Who did I choose?", "choices": [
			{"label": "Those who stayed.",          "on_select": _f1_chose_stayed.bind(es)},
			{"label": "The children.",              "on_select": _f1_chose_children.bind(es)},
			{"label": "I don't know.",              "on_select": _f1_chose_unsure.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1_chose_stayed(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "Entonces elegiste bien. Aunque duela."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "Then you chose right. Even if it hurts."}]
	_finish_f1_blessing(lines_es if es else lines_en, es)

func _f1_chose_children(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(silencio. asiente despacio)"},
		{"speaker": "JEICOK", "text": "Él seguía esperando que fueras."},
		{"speaker": "JEICOK", "text": "(pausa muy larga, sin mirar)"},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(silence. nods slowly)"},
		{"speaker": "JEICOK", "text": "He was still waiting for you to come."},
		{"speaker": "JEICOK", "text": "(very long pause, not looking up)"},
	]
	_finish_f1_blessing(lines_es if es else lines_en, es)

func _f1_chose_unsure(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "A veces no saberlo es lo más honesto."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "Sometimes not knowing is the most honest answer."}]
	_finish_f1_blessing(lines_es if es else lines_en, es)

func _f1_why_not_you(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Porque algunas personas… solo terminan de romperse cuando ven ciertos rostros."},
		{"speaker": "JEICOK", "text": "El mío era uno de esos."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Because some people… only finish breaking when they see certain faces."},
		{"speaker": "JEICOK", "text": "Mine was one of them."},
	]
	_finish_f1_blessing(lines_es if es else lines_en, es)

func _f1_didnt_know(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Y aun así llegaste. Y aun así terminaste."},
		{"speaker": "JEICOK", "text": "El Quince tiene formas extrañas de encontrar a su gente."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "And yet you arrived. And yet you finished it."},
		{"speaker": "JEICOK", "text": "The XV has strange ways of finding its people."},
	]
	_finish_f1_blessing(lines_es if es else lines_en, es)

func _f1_you_knew_him(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Hace mucho tiempo."},
		{"speaker": "JEICOK", "text": "(pausa) Tanto que casi no puedo recordar cómo era antes de irse."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "A long time ago."},
		{"speaker": "JEICOK", "text": "(pause) So long that I can barely remember what he was like before he left."},
	]
	_finish_f1_blessing(lines_es if es else lines_en, es)

func _f1_from_corpse(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Esa armadura no llega a cualquier mano."},
		{"speaker": "JEICOK", "text": "¿Dónde fue?", "choices": [
			{"label": "Al norte.",                  "on_select": _f1_from_north.bind(es)},
			{"label": "No importa.",                "on_select": _f1_doesnt_matter.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That armor doesn't end up in just anyone's hands."},
		{"speaker": "JEICOK", "text": "Where was it?", "choices": [
			{"label": "Up north.",                  "on_select": _f1_from_north.bind(es)},
			{"label": "Doesn't matter.",            "on_select": _f1_doesnt_matter.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1_doesnt_matter(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Para ti quizá no. Para mí… puede que sí."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Maybe not for you. For me… it might."},
	]
	_finish_f1_blessing(lines_es if es else lines_en, es)

func _f1_recognize(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Sí."},
		{"speaker": "JEICOK", "text": "(silencio) ¿De dónde la tienes?", "choices": [
			{"label": "Del norte.",                 "on_select": _f1_from_north.bind(es)},
			{"label": "De alguien llamado Varek.",  "on_select": _f1_named_varek.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Yes."},
		{"speaker": "JEICOK", "text": "(silence) Where did you get it?", "choices": [
			{"label": "From the north.",            "on_select": _f1_from_north.bind(es)},
			{"label": "From someone named Varek.",  "on_select": _f1_named_varek.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f1_didnt_ask(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "No pasa nada."},
		{"speaker": "JEICOK", "text": "Las cosas llegan a las manos que tienen que llegar."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That's alright."},
		{"speaker": "JEICOK", "text": "Things find the hands they're meant to find."},
	]
	_finish_f1_blessing(lines_es if es else lines_en, es)

func _finish_f1_blessing(preamble: Array, es: bool) -> void:
	var blessing_es: Array = [
		{"speaker": "JEICOK", "text": "(pone la mano sobre la armadura)"},
		{"speaker": "JEICOK", "text": "El Quince tiene formas extrañas de encontrar a su gente."},
		{"speaker": "JEICOK", "text": "Quizá llegaste tarde a nuestra historia. O quizá llegaste justo cuando hacía falta."},
		{"speaker": "JEICOK", "text": "Pásate por la Casa del Quince cuando puedas."},
	]
	var blessing_en: Array = [
		{"speaker": "JEICOK", "text": "(places a hand on the armor)"},
		{"speaker": "JEICOK", "text": "The XV has strange ways of finding its people."},
		{"speaker": "JEICOK", "text": "Maybe you arrived late to our story. Or maybe you arrived just when it was needed."},
		{"speaker": "JEICOK", "text": "Stop by the House of the XV when you can."},
	]
	var full: Array = preamble + (blessing_es if es else blessing_en)
	DialogueManager.set_flag("jeicok_armor_recognized", true)
	DialogueManager.set_flag("jeicok_varek_discussion_done", true)
	DialogueManager.set_flag("jeicok_quest_state", 2)
	_pending_ending_path = "F1"
	DialogueManager.show_sequence(full)
	if not DialogueManager.dialogue_ended.is_connected(_give_blessed_armor):
		DialogueManager.dialogue_ended.connect(_give_blessed_armor, CONNECT_ONE_SHOT)

# ── PATH F2 — Varek muerto, sin armadura, primer encuentro ───────────────────

func _dlg_f2_encounter(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Las cenizas están más tranquilas hoy.", "choices": [
			{"label": "¿Eso significa algo?",         "on_select": _f2_meaning.bind(es)},
			{"label": "¿Siempre cae ceniza aquí?",    "on_select": _f2_always_ash.bind(es)},
			{"label": "...",                           "on_select": _f2_silence.bind(es)},
			{"label": "No vine a hablar del clima.",  "on_select": _f2_direct.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "The ashes are quieter today.", "choices": [
			{"label": "Does that mean something?",    "on_select": _f2_meaning.bind(es)},
			{"label": "Does ash always fall here?",   "on_select": _f2_always_ash.bind(es)},
			{"label": "...",                           "on_select": _f2_silence.bind(es)},
			{"label": "I didn't come to talk about the weather.", "on_select": _f2_direct.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _f2_meaning(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Significa que por unas horas… la gente cree que el mundo puede descansar."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "It means that for a few hours… people believe the world can rest."},
	]
	_f2_transition_to_quince(lines_es if es else lines_en, es)

func _f2_always_ash(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Desde antes de que muchos nacieran. Ya nadie le presta atención."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Since before most people here were born. Nobody notices it anymore."},
	]
	_f2_transition_to_quince(lines_es if es else lines_en, es)

func _f2_silence(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(te observa un momento)"},
		{"speaker": "JEICOK", "text": "No está mal eso."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(watches you for a moment)"},
		{"speaker": "JEICOK", "text": "That's not a bad thing."},
	]
	_f2_transition_to_quince(lines_es if es else lines_en, es)

func _f2_direct(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Entonces quizá viniste porque todavía buscas algo."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Then maybe you came because you're still looking for something."},
	]
	_f2_transition_to_quince(lines_es if es else lines_en, es)

func _f2_transition_to_quince(preamble: Array, es: bool) -> void:
	var cont_es: Array = [
		{"speaker": "JEICOK", "text": "No eres de Valdrek.", "choices": [
			{"label": "¿Y tú?",                    "on_select": _f2_are_you_from_here.bind(es)},
			{"label": "No. Solo estoy de paso.",   "on_select": _f2_passing.bind(es)},
			{"label": "Vine porque alguien murió al norte.", "on_select": _f2_varek_reveal.bind(es)},
		]},
	]
	var cont_en: Array = [
		{"speaker": "JEICOK", "text": "You're not from Valdrek.", "choices": [
			{"label": "And you?",                  "on_select": _f2_are_you_from_here.bind(es)},
			{"label": "No. Just passing through.", "on_select": _f2_passing.bind(es)},
			{"label": "I came because someone died up north.", "on_select": _f2_varek_reveal.bind(es)},
		]},
	]
	DialogueManager.show_sequence(preamble + (cont_es if es else cont_en))

func _f2_are_you_from_here(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(pausa) Lo tuve."},
		{"speaker": "JEICOK", "text": "Un lugar al que pertenecía. La Casa del Quince."},
		{"speaker": "JEICOK", "text": "Hubo gente que se fue. Algunos ya no pueden volver.", "choices": [
			{"label": "¿Varek Mourne?",             "on_select": _f2_varek_reveal.bind(es)},
			{"label": "¿Qué pasó con ellos?",       "on_select": _f2_what_happened.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(pause) I did."},
		{"speaker": "JEICOK", "text": "A place I belonged to. The House of the XV."},
		{"speaker": "JEICOK", "text": "There were people who left. Some of them can't come back anymore.", "choices": [
			{"label": "Varek Mourne?",              "on_select": _f2_varek_reveal.bind(es)},
			{"label": "What happened to them?",     "on_select": _f2_what_happened.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f2_passing(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "La mayoría que pasa por aquí también lo dice."},
		{"speaker": "JEICOK", "text": "¿Vienes del norte?", "choices": [
			{"label": "Sí.",                        "on_select": _f2_from_north_yes.bind(es)},
			{"label": "No.",                        "on_select": Callable()},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Most people who come through here say the same thing."},
		{"speaker": "JEICOK", "text": "Coming from the north?", "choices": [
			{"label": "Yes.",                       "on_select": _f2_from_north_yes.bind(es)},
			{"label": "No.",                        "on_select": Callable()},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f2_from_north_yes(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(pausa) ¿Hay algún campamento al norte? ¿Guardia de Hierro Hueco?", "choices": [
			{"label": "Ya no.",                     "on_select": _f2_varek_reveal.bind(es)},
			{"label": "Vi algo, sí.",               "on_select": _f2_varek_reveal.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(pause) Is there a camp up north? Hollow Iron Guard?", "choices": [
			{"label": "Not anymore.",               "on_select": _f2_varek_reveal.bind(es)},
			{"label": "I saw something, yes.",      "on_select": _f2_varek_reveal.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f2_what_happened(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Tomaron distintos caminos. Algunos por convicción. Otros por miedo."},
		{"speaker": "JEICOK", "text": "Hubo uno que tardé mucho en entender.", "choices": [
			{"label": "¿Quién?",                    "on_select": _f2_varek_reveal.bind(es)},
			{"label": "No tienes que contarlo.",    "on_select": _f2_no_need.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "They took different roads. Some by conviction. Others by fear."},
		{"speaker": "JEICOK", "text": "There was one I took a long time to understand.", "choices": [
			{"label": "Who?",                       "on_select": _f2_varek_reveal.bind(es)},
			{"label": "You don't have to tell me.", "on_select": _f2_no_need.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f2_no_need(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(asiente) Ya lo sé. Pero hoy las cenizas están más tranquilas."},
		{"speaker": "JEICOK", "text": "Creo que por unas horas… también puedo estarlo yo."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(nods) I know. But today the ashes are quieter."},
		{"speaker": "JEICOK", "text": "I think for a few hours… I can be too."},
	]
	DialogueManager.set_flag("jeicok_varek_discussion_done", true)
	DialogueManager.set_flag("jeicok_talks", 1)
	DialogueManager.show_sequence(lines_es if es else lines_en)
	_connect_f2_ending()

func _f2_varek_reveal(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Varek Mourne."},
		{"speaker": "JEICOK", "text": "(silencio) ¿Lo viste al norte?", "choices": [
			{"label": "Está muerto.",               "on_select": _f2_varek_dead_confirm.bind(es)},
			{"label": "No sé qué encontré.",        "on_select": _f2_uncertain.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Varek Mourne."},
		{"speaker": "JEICOK", "text": "(silence) Did you see him up north?", "choices": [
			{"label": "He's dead.",                 "on_select": _f2_varek_dead_confirm.bind(es)},
			{"label": "I don't know what I found.", "on_select": _f2_uncertain.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f2_varek_dead_confirm(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(largo silencio)"},
		{"speaker": "JEICOK", "text": "Gracias por decírmelo."},
		{"speaker": "JEICOK", "text": "Había una armadura con él. ¿Roja y blanca? ¿Insignia de quince muescas?", "choices": [
			{"label": "No la vi.",                  "on_select": _f2_no_armor_seen.bind(es)},
			{"label": "No la tengo.",               "on_select": _f2_no_longer_have.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(long silence)"},
		{"speaker": "JEICOK", "text": "Thank you for telling me."},
		{"speaker": "JEICOK", "text": "There was armor with him. Red and white? Fifteen-notch insignia?", "choices": [
			{"label": "I didn't see it.",           "on_select": _f2_no_armor_seen.bind(es)},
			{"label": "I don't have it.",           "on_select": _f2_no_longer_have.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f2_no_armor_seen(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Si algún día la encuentras… tráela."},
		{"speaker": "JEICOK", "text": "Merece terminar aquí."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "If you ever find it… bring it here."},
		{"speaker": "JEICOK", "text": "It deserves to end up here."},
	]
	DialogueManager.set_flag("bring_quince_armor_to_jeicok", true)
	DialogueManager.set_flag("jeicok_varek_discussion_done", true)
	DialogueManager.set_flag("varek_death_revealed_to_jeicok", true)
	DialogueManager.set_flag("jeicok_talks", 1)
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _f2_no_longer_have(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Está bien."},
		{"speaker": "JEICOK", "text": "Lo que importa ya ocurrió."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That's alright."},
		{"speaker": "JEICOK", "text": "What matters already happened."},
	]
	DialogueManager.set_flag("jeicok_varek_discussion_done", true)
	DialogueManager.set_flag("varek_death_revealed_to_jeicok", true)
	DialogueManager.set_flag("jeicok_talks", 1)
	DialogueManager.show_sequence(lines_es if es else lines_en)
	_connect_f2_ending()

func _f2_uncertain(es: bool) -> void:
	DialogueManager.set_flag("varek_status_uncertain", true)
	DialogueManager.set_flag("jeicok_talks", 1)
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Está bien. Vuelve cuando sepas más."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That's fine. Come back when you know more."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# ── Seguimiento: varek_status_uncertain ──────────────────────────────────────

func _dlg_varek_uncertain_followup(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Dijiste que no sabías lo que encontraste al norte.", "choices": [
			{"label": "Varek está muerto.",             "on_select": _uncertain_dead.bind(es)},
			{"label": "Sigo sin saber bien.",           "on_select": _uncertain_still.bind(es)},
			{"label": "Vi su campamento vacío.",        "on_select": _uncertain_camp.bind(es)},
			{"label": "No encontré nada concluyente.", "on_select": _uncertain_nothing.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "You said you weren't sure what you found up north.", "choices": [
			{"label": "Varek is dead.",                 "on_select": _uncertain_dead.bind(es)},
			{"label": "I still don't know.",            "on_select": _uncertain_still.bind(es)},
			{"label": "I saw his camp, empty.",         "on_select": _uncertain_camp.bind(es)},
			{"label": "Nothing conclusive.",            "on_select": _uncertain_nothing.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _uncertain_dead(es: bool) -> void:
	DialogueManager.set_flag("varek_status_uncertain", false)
	_f2_varek_dead_confirm(es)

func _uncertain_still(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "El norte tiene esa costumbre. No da respuestas limpias."},
		{"speaker": "JEICOK", "text": "Cuando lo sepas, vuelve."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "The north has that habit. It doesn't give clean answers."},
		{"speaker": "JEICOK", "text": "When you know, come back."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _uncertain_camp(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Vacío."},
		{"speaker": "JEICOK", "text": "(silencio) ¿Había armadura roja y blanca? ¿Algún signo del Quince?", "choices": [
			{"label": "Sí.",                        "on_select": _uncertain_camp_armor.bind(es)},
			{"label": "No vi nada.",                "on_select": _uncertain_camp_nothing.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Empty."},
		{"speaker": "JEICOK", "text": "(silence) Was there red and white armor? Any sign of the XV?", "choices": [
			{"label": "Yes.",                       "on_select": _uncertain_camp_armor.bind(es)},
			{"label": "I didn't see anything.",     "on_select": _uncertain_camp_nothing.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _uncertain_camp_armor(es: bool) -> void:
	DialogueManager.set_flag("varek_status_uncertain", false)
	var lines_es: Array = [{"speaker": "JEICOK", "text": "Tráela cuando puedas."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "Bring it when you can."}]
	DialogueManager.set_flag("bring_quince_armor_to_jeicok", true)
	DialogueManager.set_flag("jeicok_varek_discussion_done", true)
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _uncertain_camp_nothing(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Entonces sigue buscando. O no."},
		{"speaker": "JEICOK", "text": "Hay cosas que uno termina sabiendo sin necesitar pruebas."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Then keep looking. Or don't."},
		{"speaker": "JEICOK", "text": "There are things you end up knowing without needing proof."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _uncertain_nothing(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "El norte raramente da respuestas limpias."},
		{"speaker": "JEICOK", "text": "Cuando las tengas, vuelve."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "The north rarely gives clean answers."},
		{"speaker": "JEICOK", "text": "When you have them, come back."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# ── Traer armadura tarde ──────────────────────────────────────────────────────

func _dlg_bring_armor_late(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "(mira la armadura)"},
		{"speaker": "JEICOK", "text": "La encontraste.", "choices": [
			{"label": "Era lo que buscabas.",       "on_select": _late_armor_yes.bind(es)},
			{"label": "No sé si cambia algo.",      "on_select": _late_armor_unsure.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "(looks at the armor)"},
		{"speaker": "JEICOK", "text": "You found it.", "choices": [
			{"label": "It was what you were looking for.", "on_select": _late_armor_yes.bind(es)},
			{"label": "I don't know if it changes anything.", "on_select": _late_armor_unsure.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _late_armor_yes(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Sí. Creo que sí."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Yes. I think it does."},
	]
	_finish_f1_blessing(lines_es if es else lines_en, es)

func _late_armor_unsure(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Quizá no cambia lo que pasó. Pero cambia lo que puede pasar."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Maybe it doesn't change what happened. But it changes what can happen."},
	]
	_finish_f1_blessing(lines_es if es else lines_en, es)

# ── Post quest ────────────────────────────────────────────────────────────────

func _dlg_post_quest(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Pásate por la Casa del Quince cuando puedas."},
		{"speaker": "JEICOK", "text": "Ya eres bienvenido."},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "Stop by the House of the XV when you can."},
		{"speaker": "JEICOK", "text": "You're welcome there."},
	]
	return steps_es if es else steps_en

# ── Armadura bendecida ────────────────────────────────────────────────────────

func _give_blessed_armor() -> void:
	if DialogueManager.get_flag("armor_blessed"):
		return
	DialogueManager.set_flag("armor_blessed", true)
	var bag_idx: int = InventorySystem.bag.find("quince_armor")
	if bag_idx >= 0:
		InventorySystem.bag.remove_at(bag_idx)
	elif InventorySystem.equipped.get("chest") == "quince_armor":
		var player_nodes := get_tree().get_nodes_in_group("player")
		if not player_nodes.is_empty():
			InventorySystem._remove_bonuses(player_nodes[0], "quince_armor")
		InventorySystem.equipped["chest"] = ""
	InventorySystem.add_or_drop("quince_armor_blessed", global_position)
	InventorySystem.add_or_drop("insignia_xv", global_position)
	InventorySystem.inventory_changed.emit()
	if not _pending_ending_path.is_empty():
		var ending_path := _pending_ending_path
		_pending_ending_path = ""
		GameManager.trigger_quest_ending(ending_path)

func _connect_f2_ending() -> void:
	if not DialogueManager.dialogue_ended.is_connected(_trigger_f2_ending):
		DialogueManager.dialogue_ended.connect(_trigger_f2_ending, CONNECT_ONE_SHOT)

func _trigger_f2_ending() -> void:
	GameManager.trigger_quest_ending("F2")

# ── VDBM: Varek muerto antes del primer encuentro con Jeicok ─────────────────
# A — primer encuentro con armadura equipada (Jeicok la ve)

func _dlg_vdbm_first_meeting_wearing_armor(es: bool) -> Array:
	var choices_es: Array = [
		{"label": "Vine del norte.",                          "on_select": _vdbm_a_from_north.bind(es)},
		{"label": "Encontré esta armadura ahí.",              "on_select": _vdbm_a_found_armor.bind(es)},
		{"label": "¿La reconoces?",                          "on_select": _vdbm_a_recognize.bind(es)},
		{"label": "...",                                      "on_select": _vdbm_a_silence.bind(es)},
	]
	var choices_en: Array = [
		{"label": "I came from the north.",                   "on_select": _vdbm_a_from_north.bind(es)},
		{"label": "I found this armor up there.",             "on_select": _vdbm_a_found_armor.bind(es)},
		{"label": "Do you recognize it?",                    "on_select": _vdbm_a_recognize.bind(es)},
		{"label": "...",                                      "on_select": _vdbm_a_silence.bind(es)},
	]
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Ese rojo… ese blanco."},
		{"speaker": "JEICOK", "text": "Hace tiempo que no veía esos colores juntos así."},
		{"speaker": "JEICOK", "text": "¿De dónde eres?", "choices": choices_es},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "That red… that white."},
		{"speaker": "JEICOK", "text": "It's been a while since I've seen those colors together like that."},
		{"speaker": "JEICOK", "text": "Where are you from?", "choices": choices_en},
	]
	return steps_es if es else steps_en

func _vdbm_a_from_north(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(baja la mirada hacia la armadura)"},
		{"speaker": "JEICOK", "text": "Había alguien al norte con esa armadura."},
		{"speaker": "JEICOK", "text": "¿Varek Mourne?", "choices": [
			{"label": "Sí. Está muerto.",        "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
			{"label": "Lo maté yo.",             "on_select": _vdbm_a_i_killed_him.bind(es)},
			{"label": "No sé su nombre.",        "on_select": _vdbm_a_dont_know_name.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(looks down at the armor)"},
		{"speaker": "JEICOK", "text": "There was someone up north with that armor."},
		{"speaker": "JEICOK", "text": "Varek Mourne?", "choices": [
			{"label": "Yes. He's dead.",         "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
			{"label": "I killed him.",           "on_select": _vdbm_a_i_killed_him.bind(es)},
			{"label": "I don't know his name.",  "on_select": _vdbm_a_dont_know_name.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_a_found_armor(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Esa armadura no llega a cualquier mano."},
		{"speaker": "JEICOK", "text": "¿Había un hombre con ella? ¿Varek Mourne?", "choices": [
			{"label": "Sí. Ya no está.",                  "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
			{"label": "Lo maté.",                         "on_select": _vdbm_a_i_killed_him.bind(es)},
			{"label": "Estaba muerto cuando llegué.",     "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That armor doesn't end up in just anyone's hands."},
		{"speaker": "JEICOK", "text": "Was there a man with it? Varek Mourne?", "choices": [
			{"label": "Yes. He's gone.",                  "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
			{"label": "I killed him.",                    "on_select": _vdbm_a_i_killed_him.bind(es)},
			{"label": "He was already dead when I arrived.", "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_a_recognize(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Sí."},
		{"speaker": "JEICOK", "text": "(silencio) ¿Cómo llegó a tus manos?", "choices": [
			{"label": "La tomé del norte.",         "on_select": _vdbm_a_from_north.bind(es)},
			{"label": "Varek Mourne está muerto.",  "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Yes."},
		{"speaker": "JEICOK", "text": "(silence) How did it come to you?", "choices": [
			{"label": "I took it from the north.",  "on_select": _vdbm_a_from_north.bind(es)},
			{"label": "Varek Mourne is dead.",      "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_a_silence(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(te observa. mira la armadura)"},
		{"speaker": "JEICOK", "text": "Esa armadura venía del norte.", "choices": [
			{"label": "Sí.",                        "on_select": _vdbm_a_from_north.bind(es)},
			{"label": "Varek Mourne está muerto.",  "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(watches you. looks at the armor)"},
		{"speaker": "JEICOK", "text": "That armor came from the north.", "choices": [
			{"label": "Yes.",                       "on_select": _vdbm_a_from_north.bind(es)},
			{"label": "Varek Mourne is dead.",      "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_a_i_killed_him(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(silencio muy largo)"},
		{"speaker": "JEICOK", "text": "¿Por qué?", "choices": [
			{"label": "Me atacó.",                        "on_select": _vdbm_a_why_attacked.bind(es)},
			{"label": "Había un contrato sobre alguien.", "on_select": _vdbm_a_why_contract.bind(es)},
			{"label": "No pregunté razones.",             "on_select": _vdbm_a_why_no_reason.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(very long silence)"},
		{"speaker": "JEICOK", "text": "Why?", "choices": [
			{"label": "He attacked me.",                  "on_select": _vdbm_a_why_attacked.bind(es)},
			{"label": "There was a contract on someone.", "on_select": _vdbm_a_why_contract.bind(es)},
			{"label": "I didn't ask for reasons.",        "on_select": _vdbm_a_why_no_reason.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_a_why_attacked(es: bool) -> void:
	_vdbm_jeicok_reacts_to_varek_death([{"speaker": "JEICOK", "text": "(asiente)" if es else "(nods)"}], es)

func _vdbm_a_why_contract(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "(sin sorpresa) Eso suena a Varek."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "(no surprise) That sounds like Varek."}]
	_vdbm_jeicok_reacts_to_varek_death(lines_es if es else lines_en, es)

func _vdbm_a_why_no_reason(es: bool) -> void:
	_vdbm_jeicok_reacts_to_varek_death([{"speaker": "JEICOK", "text": "(asiente despacio)" if es else "(nods slowly)"}], es)

func _vdbm_a_dont_know_name(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Varek Mourne. Era del Quince."},
		{"speaker": "JEICOK", "text": "(silencio)"},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Varek Mourne. He was of the XV."},
		{"speaker": "JEICOK", "text": "(silence)"},
	]
	_vdbm_jeicok_reacts_to_varek_death(lines_es if es else lines_en, es)

# B — primer encuentro sin armadura visible

func _dlg_vdbm_first_meeting_no_visible_armor(es: bool) -> Array:
	var choices_es: Array = [
		{"label": "¿Eso significa algo?",        "on_select": _vdbm_b_meaning.bind(es)},
		{"label": "Vine del norte.",              "on_select": _vdbm_b_from_north.bind(es)},
		{"label": "...",                          "on_select": _vdbm_b_silence.bind(es)},
		{"label": "No vine a hablar del clima.",  "on_select": _vdbm_b_direct.bind(es)},
	]
	var choices_en: Array = [
		{"label": "Does that mean something?",   "on_select": _vdbm_b_meaning.bind(es)},
		{"label": "I came from the north.",      "on_select": _vdbm_b_from_north.bind(es)},
		{"label": "...",                          "on_select": _vdbm_b_silence.bind(es)},
		{"label": "I didn't come to talk about the weather.", "on_select": _vdbm_b_direct.bind(es)},
	]
	return [{"speaker": "JEICOK", "text": "Las cenizas están más tranquilas hoy." if es else "The ashes are quieter today.", "choices": choices_es if es else choices_en}]

func _vdbm_b_meaning(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Que por unas horas… la gente cree que el mundo puede descansar."},
		{"speaker": "JEICOK", "text": "No eres de Valdrek.", "choices": [
			{"label": "No. Vine del norte.",      "on_select": _vdbm_b_from_north.bind(es)},
			{"label": "No. Solo estoy de paso.",  "on_select": _vdbm_b_passing.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That for a few hours… people believe the world can rest."},
		{"speaker": "JEICOK", "text": "You're not from Valdrek.", "choices": [
			{"label": "No. I came from the north.", "on_select": _vdbm_b_from_north.bind(es)},
			{"label": "No. Just passing through.", "on_select": _vdbm_b_passing.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_b_silence(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(te observa un momento)"},
		{"speaker": "JEICOK", "text": "No está mal eso. ¿Vienes del norte?", "choices": [
			{"label": "Sí.",  "on_select": _vdbm_b_from_north.bind(es)},
			{"label": "No.",  "on_select": _vdbm_b_defer.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(watches you for a moment)"},
		{"speaker": "JEICOK", "text": "That's not a bad thing. Coming from the north?", "choices": [
			{"label": "Yes.", "on_select": _vdbm_b_from_north.bind(es)},
			{"label": "No.",  "on_select": _vdbm_b_defer.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_b_direct(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "¿Qué buscas?", "choices": [
			{"label": "Vine del norte. Hay algo que debes saber.", "on_select": _vdbm_b_from_north.bind(es)},
			{"label": "Solo quería ver el lugar.",                 "on_select": _vdbm_b_passing.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "What are you looking for?", "choices": [
			{"label": "I came from the north. There's something you should know.", "on_select": _vdbm_b_from_north.bind(es)},
			{"label": "Just wanted to see the place.",                             "on_select": _vdbm_b_passing.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_b_passing(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "La mayoría que pasa por aquí también lo dice."},
		{"speaker": "JEICOK", "text": "¿Vienes del norte?", "choices": [
			{"label": "Sí. Vi algo ahí.",  "on_select": _vdbm_b_from_north.bind(es)},
			{"label": "No.",               "on_select": _vdbm_b_defer.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Most people who come through say the same thing."},
		{"speaker": "JEICOK", "text": "Coming from the north?", "choices": [
			{"label": "Yes. I saw something.", "on_select": _vdbm_b_from_north.bind(es)},
			{"label": "No.",                   "on_select": _vdbm_b_defer.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_b_defer(es: bool) -> void:
	DialogueManager.set_flag("vdbm_intro_deferred", true)
	var lines_es: Array = [{"speaker": "JEICOK", "text": "(asiente) Está bien. Ya nos conoceremos."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "(nods) That's fine. We'll meet properly."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_b_from_north(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(pausa)"},
		{"speaker": "JEICOK", "text": "¿Campamento? ¿Guardia de Hierro Hueco?", "choices": [
			{"label": "Había uno. Ya no.",              "on_select": _vdbm_b_hint_gone.bind(es)},
			{"label": "Había un hombre. Varek Mourne.", "on_select": _vdbm_b_name_varek.bind(es)},
			{"label": "Vi algo. Ya no está.",           "on_select": _vdbm_b_hint_gone.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(pause)"},
		{"speaker": "JEICOK", "text": "A camp? Hollow Iron Guard?", "choices": [
			{"label": "There was one. Not anymore.",    "on_select": _vdbm_b_hint_gone.bind(es)},
			{"label": "There was a man. Varek Mourne.", "on_select": _vdbm_b_name_varek.bind(es)},
			{"label": "I saw something. It's gone.",    "on_select": _vdbm_b_hint_gone.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_b_hint_gone(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "¿Varek Mourne?", "choices": [
			{"label": "Sí. Está muerto.",        "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
			{"label": "No sé su nombre.",        "on_select": _vdbm_b_dont_know.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Varek Mourne?", "choices": [
			{"label": "Yes. He's dead.",         "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
			{"label": "I don't know his name.",  "on_select": _vdbm_b_dont_know.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_b_dont_know(es: bool) -> void:
	# B4.3 collapsed: single Jeicok line → directo a reacción
	_vdbm_jeicok_reacts_to_varek_death([
		{"speaker": "JEICOK", "text": "Varek Mourne. Era del Quince." if es else "Varek Mourne. He was of the XV."},
	], es)

func _vdbm_b_name_varek(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(silencio)"},
		{"speaker": "JEICOK", "text": "¿Qué pasó con él?", "choices": [
			{"label": "Está muerto.",        "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
			{"label": "Lo maté.",            "on_select": _vdbm_b_i_killed_him.bind(es)},
			{"label": "Murió peleando.",     "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(silence)"},
		{"speaker": "JEICOK", "text": "What happened to him?", "choices": [
			{"label": "He's dead.",          "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
			{"label": "I killed him.",       "on_select": _vdbm_b_i_killed_him.bind(es)},
			{"label": "He died fighting.",   "on_select": _vdbm_jeicok_reacts_to_varek_death.bind([], es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_b_i_killed_him(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(silencio muy largo)"},
		{"speaker": "JEICOK", "text": "¿Por qué?", "choices": [
			{"label": "Me atacó.",               "on_select": _vdbm_b_why_attacked.bind(es)},
			{"label": "No pregunté razones.",    "on_select": _vdbm_b_why_no_reason.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(very long silence)"},
		{"speaker": "JEICOK", "text": "Why?", "choices": [
			{"label": "He attacked me.",         "on_select": _vdbm_b_why_attacked.bind(es)},
			{"label": "I didn't ask for reasons.", "on_select": _vdbm_b_why_no_reason.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_b_why_attacked(es: bool) -> void:
	_vdbm_jeicok_reacts_to_varek_death([{"speaker": "JEICOK", "text": "(asiente)" if es else "(nods)"}], es)

func _vdbm_b_why_no_reason(es: bool) -> void:
	_vdbm_jeicok_reacts_to_varek_death([{"speaker": "JEICOK", "text": "(asiente despacio)" if es else "(nods slowly)"}], es)

# C — retorno tras "Déjalo" (vdbm_intro_deferred)

func _dlg_vdbm_return_unresolved(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Volviste.", "choices": [
			{"label": "Sí. Hay algo que debía contarte.", "on_select": _vdbm_c_ready_to_talk.bind(es)},
			{"label": "Solo a ver el lugar.",             "on_select": _vdbm_c_not_yet.bind(es)},
			{"label": "...",                              "on_select": _vdbm_c_silence.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "You're back.", "choices": [
			{"label": "Yes. There's something I had to tell you.", "on_select": _vdbm_c_ready_to_talk.bind(es)},
			{"label": "Just to see the place.",                    "on_select": _vdbm_c_not_yet.bind(es)},
			{"label": "...",                                       "on_select": _vdbm_c_silence.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _vdbm_c_ready_to_talk(es: bool) -> void:
	DialogueManager.set_flag("vdbm_intro_deferred", false)
	_vdbm_jeicok_reacts_to_varek_death([], es)

func _vdbm_c_not_yet(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "(asiente) El lugar no va a ningún lado. Ni yo."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "(nods) The place isn't going anywhere. Neither am I."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_c_silence(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "(te observa un momento) Está bien. Cuando estés listo."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "(watches you for a moment) That's fine. When you're ready."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# D — nodo común: Jeicok procesa la muerte de Varek

func _vdbm_jeicok_reacts_to_varek_death(preamble: Array, es: bool) -> void:
	DialogueManager.set_flag("varek_death_revealed_to_jeicok", true)
	DialogueManager.set_flag("jeicok_varek_discussion_done",   true)
	DialogueManager.set_flag("vdbm_intro_deferred",            false)
	DialogueManager.set_flag("knows_quince",                   true)
	var core_es: Array = [
		{"speaker": "JEICOK", "text": "(largo silencio)"},
		{"speaker": "JEICOK", "text": "Gracias por decírmelo."},
		{"speaker": "JEICOK", "text": "Varek era del Quince. La Casa del Quince. Vivíamos por un Acta, y él la rompió."},
		{"speaker": "JEICOK", "text": "Llevaba años esperando saber cómo terminaba.", "choices": [
			{"label": "¿Qué era el Quince?",         "on_select": _vdbm_bastion_lore.bind(es)},
			{"label": "¿Qué le pasó al Acta?",       "on_select": _vdbm_bastion_lore.bind(es)},
			{"label": "¿Qué pasa ahora?",            "on_select": _vdbm_armor_question.bind(es)},
			{"label": "...",                         "on_select": _vdbm_armor_question.bind(es)},
		]},
	]
	var core_en: Array = [
		{"speaker": "JEICOK", "text": "(long silence)"},
		{"speaker": "JEICOK", "text": "Thank you for telling me."},
		{"speaker": "JEICOK", "text": "Varek was of the XV. The House of the XV. We lived by a Charter, and he broke it."},
		{"speaker": "JEICOK", "text": "I'd been waiting years to know how it ended.", "choices": [
			{"label": "What was the XV?",             "on_select": _vdbm_bastion_lore.bind(es)},
			{"label": "What happened to the Charter?", "on_select": _vdbm_bastion_lore.bind(es)},
			{"label": "What happens now?",            "on_select": _vdbm_armor_question.bind(es)},
			{"label": "...",                          "on_select": _vdbm_armor_question.bind(es)},
		]},
	]
	DialogueManager.show_sequence(preamble + (core_es if es else core_en))

# E — lore del Bastión / Casa del Quince

func _vdbm_bastion_lore(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "El Quince no era una orden. Era una forma de vivir."},
		{"speaker": "JEICOK", "text": "Quince personas que eligieron quedarse cuando todos los demás se fueron."},
		{"speaker": "JEICOK", "text": "Escribimos un Acta. No de leyes. De compromisos."},
		{"speaker": "JEICOK", "text": "Varek fue el primero en irse. Y cuando se fue, se llevó a seis."},
		{"speaker": "JEICOK", "text": "(pausa) Ya no importa quién tenía razón."},
		{"speaker": "JEICOK", "text": "Importa quién quedó.", "choices": [
			{"label": "¿Cuántos quedaron?",         "on_select": _vdbm_bastion_how_many.bind(es)},
			{"label": "¿Qué pasa con la armadura?", "on_select": _vdbm_armor_question.bind(es)},
			{"label": "...",                        "on_select": _vdbm_armor_question.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "The XV wasn't an order. It was a way of living."},
		{"speaker": "JEICOK", "text": "Fifteen people who chose to stay when everyone else left."},
		{"speaker": "JEICOK", "text": "We wrote a Charter. Not of laws. Of commitments."},
		{"speaker": "JEICOK", "text": "Varek was the first to leave. And when he left, he took six with him."},
		{"speaker": "JEICOK", "text": "(pause) It no longer matters who was right."},
		{"speaker": "JEICOK", "text": "What matters is who stayed.", "choices": [
			{"label": "How many stayed?",         "on_select": _vdbm_bastion_how_many.bind(es)},
			{"label": "What about the armor?",    "on_select": _vdbm_armor_question.bind(es)},
			{"label": "...",                      "on_select": _vdbm_armor_question.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_bastion_how_many(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Suficientes para mantener la Casa en pie."},
		{"speaker": "JEICOK", "text": "No todos sobrevivimos igual. Pero seguimos aquí."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Enough to keep the House standing."},
		{"speaker": "JEICOK", "text": "Not all of us survived the same way. But we're still here."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_vdbm_armor_question_deferred.bind(es), CONNECT_ONE_SHOT)

func _vdbm_armor_question_deferred(es: bool) -> void:
	_vdbm_armor_question(es)

# F — pregunta sobre la armadura (3 casos)

func _vdbm_armor_question(es: bool) -> void:
	if _has_base_armor_equipped():
		var lines_es: Array = [
			{"speaker": "JEICOK", "text": "(mira la armadura que llevas puesta)"},
			{"speaker": "JEICOK", "text": "La tenías todo el tiempo.", "choices": [
				{"label": "Sí.",                           "on_select": _vdbm_turn_in_proxy.bind(es)},
				{"label": "No sabía que era tuya.",        "on_select": _vdbm_f_didnt_know.bind(es)},
			]},
		]
		var lines_en: Array = [
			{"speaker": "JEICOK", "text": "(looks at the armor you're wearing)"},
			{"speaker": "JEICOK", "text": "You had it the whole time.", "choices": [
				{"label": "Yes.",                          "on_select": _vdbm_turn_in_proxy.bind(es)},
				{"label": "I didn't know it was yours.",  "on_select": _vdbm_f_didnt_know.bind(es)},
			]},
		]
		DialogueManager.show_sequence(lines_es if es else lines_en)
	elif _has_base_armor_in_bag():
		var lines_es: Array = [
			{"speaker": "JEICOK", "text": "Había una armadura con él. Roja y blanca. Insignia de quince muescas."},
			{"speaker": "JEICOK", "text": "¿La tienes?", "choices": [
				{"label": "La tengo conmigo.",  "on_select": _vdbm_turn_in_proxy.bind(es)},
				{"label": "No ahora.",          "on_select": _vdbm_f_no_armor.bind(es)},
			]},
		]
		var lines_en: Array = [
			{"speaker": "JEICOK", "text": "There was armor with him. Red and white. Fifteen-notch insignia."},
			{"speaker": "JEICOK", "text": "Do you have it?", "choices": [
				{"label": "I have it with me.", "on_select": _vdbm_turn_in_proxy.bind(es)},
				{"label": "Not right now.",     "on_select": _vdbm_f_no_armor.bind(es)},
			]},
		]
		DialogueManager.show_sequence(lines_es if es else lines_en)
	else:
		var lines_es: Array = [
			{"speaker": "JEICOK", "text": "Había una armadura con él. Roja y blanca. Insignia de quince muescas."},
			{"speaker": "JEICOK", "text": "¿La tienes?", "choices": [
				{"label": "No la vi.",    "on_select": _vdbm_f_no_armor.bind(es)},
				{"label": "No la tengo.", "on_select": _vdbm_f_no_armor.bind(es)},
			]},
		]
		var lines_en: Array = [
			{"speaker": "JEICOK", "text": "There was armor with him. Red and white. Fifteen-notch insignia."},
			{"speaker": "JEICOK", "text": "Do you have it?", "choices": [
				{"label": "I didn't see it.",   "on_select": _vdbm_f_no_armor.bind(es)},
				{"label": "I don't have it.",   "on_select": _vdbm_f_no_armor.bind(es)},
			]},
		]
		DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_f_didnt_know(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "No importa. Lo que importa es que está aquí."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "It doesn't matter. What matters is that it's here."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_vdbm_turn_in_proxy_deferred.bind(es), CONNECT_ONE_SHOT)

func _vdbm_f_no_armor(es: bool) -> void:
	DialogueManager.set_flag("bring_quince_armor_to_jeicok", true)
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Si algún día la encuentras… tráela."},
		{"speaker": "JEICOK", "text": "No importa cuánto tarde. Merece terminar aquí."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "If you ever find it… bring it here."},
		{"speaker": "JEICOK", "text": "No matter how long it takes. It deserves to end up here."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_turn_in_proxy_deferred(es: bool) -> void:
	_vdbm_turn_in_proxy(es)

# G — proxy de entrega (reemplaza modal UI)

func _vdbm_turn_in_proxy(es: bool) -> void:
	var choices_es: Array
	var choices_en: Array
	if _has_base_armor_accessible():
		choices_es = [
			{"label": "Entregar armadura.",   "on_select": _vdbm_deliver_armor.bind(es)},
			{"label": "No ahora.",            "on_select": _vdbm_defer_delivery.bind(es)},
		]
		choices_en = [
			{"label": "Hand over the armor.", "on_select": _vdbm_deliver_armor.bind(es)},
			{"label": "Not now.",             "on_select": _vdbm_defer_delivery.bind(es)},
		]
	else:
		choices_es = [{"label": "No la tengo ahora.",        "on_select": _vdbm_defer_delivery.bind(es)}]
		choices_en = [{"label": "I don't have it right now.", "on_select": _vdbm_defer_delivery.bind(es)}]
	var step_es := {"speaker": "JEICOK", "text": "(extiende la mano, en silencio)", "choices": choices_es}
	var step_en := {"speaker": "JEICOK", "text": "(holds out a hand, silent)", "choices": choices_en}
	DialogueManager.show_sequence([step_es if es else step_en])

func _vdbm_deliver_armor(es: bool) -> void:
	_vdbm_late_blessing(es)

func _vdbm_defer_delivery(es: bool) -> void:
	DialogueManager.set_flag("bring_quince_armor_to_jeicok", true)
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(asiente) Cuando puedas."},
		{"speaker": "JEICOK", "text": "Ya sé que está en buenas manos."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(nods) When you're ready."},
		{"speaker": "JEICOK", "text": "I know it's in good hands."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# H — retorno cuando bring_quince_armor_to_jeicok está activo

func _dlg_vdbm_return_for_armor(es: bool) -> Array:
	if _has_base_armor_equipped():
		var steps_es: Array = [
			{"speaker": "JEICOK", "text": "(mira la armadura)"},
			{"speaker": "JEICOK", "text": "La trajiste.", "choices": [
				{"label": "Aquí está.",     "on_select": _vdbm_deliver_armor.bind(es)},
				{"label": "Quizá después.", "on_select": _vdbm_return_defer.bind(es)},
			]},
		]
		var steps_en: Array = [
			{"speaker": "JEICOK", "text": "(looks at the armor)"},
			{"speaker": "JEICOK", "text": "You brought it.", "choices": [
				{"label": "Here it is.",   "on_select": _vdbm_deliver_armor.bind(es)},
				{"label": "Maybe later.",  "on_select": _vdbm_return_defer.bind(es)},
			]},
		]
		return steps_es if es else steps_en
	elif _has_base_armor_in_bag():
		var steps_es: Array = [
			{"speaker": "JEICOK", "text": "¿Tienes la armadura?", "choices": [
				{"label": "Sí. La tengo aquí.", "on_select": _vdbm_deliver_armor.bind(es)},
				{"label": "No ahora.",          "on_select": _vdbm_return_defer.bind(es)},
			]},
		]
		var steps_en: Array = [
			{"speaker": "JEICOK", "text": "Do you have the armor?", "choices": [
				{"label": "Yes. I have it here.", "on_select": _vdbm_deliver_armor.bind(es)},
				{"label": "Not now.",             "on_select": _vdbm_return_defer.bind(es)},
			]},
		]
		return steps_es if es else steps_en
	else:
		var steps_es: Array = [
			{"speaker": "JEICOK", "text": "Aún espero la armadura.", "choices": [
				{"label": "Sigo buscándola.",             "on_select": _vdbm_return_still_looking.bind(es)},
				{"label": "No puedo recuperarla.",        "on_select": _vdbm_close_no_blessing.bind(es)},
				{"label": "No volveré con ella.",         "on_select": _vdbm_close_no_blessing.bind(es)},
				{"label": "No quiero seguir con esto.",  "on_select": _vdbm_close_no_blessing.bind(es)},
			]},
		]
		var steps_en: Array = [
			{"speaker": "JEICOK", "text": "I'm still waiting for the armor.", "choices": [
				{"label": "Still looking for it.",          "on_select": _vdbm_return_still_looking.bind(es)},
				{"label": "I can't recover it.",            "on_select": _vdbm_close_no_blessing.bind(es)},
				{"label": "I won't be coming back with it.", "on_select": _vdbm_close_no_blessing.bind(es)},
				{"label": "I don't want to continue this.", "on_select": _vdbm_close_no_blessing.bind(es)},
			]},
		]
		return steps_es if es else steps_en

func _vdbm_return_defer(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "(asiente) Cuando estés listo."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "(nods) When you're ready."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_return_still_looking(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Lo sé."},
		{"speaker": "JEICOK", "text": "Ya sabes el camino de vuelta."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "I know."},
		{"speaker": "JEICOK", "text": "You know the way back."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# I — bendición tardía (entrega real de la armadura)

func _vdbm_late_blessing(es: bool) -> void:
	DialogueManager.set_flag("jeicok_armor_recognized",      true)
	DialogueManager.set_flag("bring_quince_armor_to_jeicok", false)
	DialogueManager.set_flag("jeicok_quest_state",           2)
	var blessing_es: Array = [
		{"speaker": "JEICOK", "text": "(pone la mano sobre la armadura)"},
		{"speaker": "JEICOK", "text": "No es una medalla."},
		{"speaker": "JEICOK", "text": "No demuestra que seas del Quince."},
		{"speaker": "JEICOK", "text": "Solo demuestra que, cuando importaba, no miraste hacia otro lado."},
		{"speaker": "JEICOK", "text": "Pásate por la Casa del Quince cuando puedas."},
	]
	var blessing_en: Array = [
		{"speaker": "JEICOK", "text": "(places a hand on the armor)"},
		{"speaker": "JEICOK", "text": "It is not a medal."},
		{"speaker": "JEICOK", "text": "It does not prove you belong to the Fifteen."},
		{"speaker": "JEICOK", "text": "It only proves that, when it mattered, you did not look away."},
		{"speaker": "JEICOK", "text": "Stop by the House of the XV when you can."},
	]
	_pending_ending_path = "F1"
	DialogueManager.show_sequence(blessing_es if es else blessing_en)
	if not DialogueManager.dialogue_ended.is_connected(_give_blessed_armor):
		DialogueManager.dialogue_ended.connect(_give_blessed_armor, CONNECT_ONE_SHOT)

# J — cierre sin bendición (blessing_locked)

func _vdbm_close_no_blessing(es: bool) -> void:
	DialogueManager.set_flag("blessing_locked",              true)
	DialogueManager.set_flag("bring_quince_armor_to_jeicok", false)
	DialogueManager.set_flag("jeicok_quest_state",           2)
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "(asiente)"},
		{"speaker": "JEICOK", "text": "Está bien."},
		{"speaker": "JEICOK", "text": "A veces el círculo no se cierra."},
		{"speaker": "JEICOK", "text": "Pero sigues siendo bienvenido."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "(nods)"},
		{"speaker": "JEICOK", "text": "That's alright."},
		{"speaker": "JEICOK", "text": "Sometimes the circle doesn't close."},
		{"speaker": "JEICOK", "text": "But you're still welcome here."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	_connect_f2_ending()

# Post-quest VDBM (tres rutas: bendición / sin bendición / fallback genérico)

func _dlg_post_vdbm(es: bool) -> Array:
	if DialogueManager.get_flag("armor_blessed"):
		return _dlg_post_vdbm_blessed(es)
	if DialogueManager.get_flag("blessing_locked"):
		return _dlg_post_vdbm_no_blessing(es)
	return _dlg_post_quest(es)

func _dlg_post_vdbm_blessed(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Hay nombres que llegan tarde."},
		{"speaker": "JEICOK", "text": "Pero aun así llegan.", "choices": [
			{"label": "Háblame de Varek.",   "on_select": _vdbm_post_blessed_varek.bind(es)},
			{"label": "Háblame del Quince.", "on_select": _vdbm_post_blessed_quince.bind(es)},
			{"label": "Solo quería verte.",  "on_select": _vdbm_post_blessed_visit.bind(es)},
			{"label": "...",                 "on_select": _vdbm_post_blessed_silence.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "Some names arrive late."},
		{"speaker": "JEICOK", "text": "But they still arrive.", "choices": [
			{"label": "Tell me about Varek.",        "on_select": _vdbm_post_blessed_varek.bind(es)},
			{"label": "Tell me about the Fifteen.",  "on_select": _vdbm_post_blessed_quince.bind(es)},
			{"label": "I only wanted to see you.",   "on_select": _vdbm_post_blessed_visit.bind(es)},
			{"label": "...",                         "on_select": _vdbm_post_blessed_silence.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _vdbm_post_blessed_varek(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Era difícil."},
		{"speaker": "JEICOK", "text": "Pero no era vacío."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "He was difficult."},
		{"speaker": "JEICOK", "text": "But he was not empty."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_post_blessed_quince(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "El Quince no era grande por sus muros."},
		{"speaker": "JEICOK", "text": "Era grande porque, incluso perdiendo, había gente que volvía."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "The Fifteen was not great because of its walls."},
		{"speaker": "JEICOK", "text": "It was great because, even while losing, there were people who returned."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_post_blessed_visit(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Entonces quédate un momento."},
		{"speaker": "JEICOK", "text": "No todo descanso necesita palabras."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Then stay for a moment."},
		{"speaker": "JEICOK", "text": "Not every rest needs words."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_post_blessed_silence(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Sí."},
		{"speaker": "JEICOK", "text": "A veces basta con no irse."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "Yes."},
		{"speaker": "JEICOK", "text": "Sometimes it is enough not to leave."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _dlg_post_vdbm_no_blessing(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "No todas las cosas vuelven."},
		{"speaker": "JEICOK", "text": "Pero algunas todavía enseñan algo al perderse.", "choices": [
			{"label": "Lo lamento.",          "on_select": _vdbm_post_no_blessing_sorry.bind(es)},
			{"label": "No sabía lo que era.", "on_select": _vdbm_post_no_blessing_did_not_know.bind(es)},
			{"label": "¿Me odias por eso?",   "on_select": _vdbm_post_no_blessing_hate.bind(es)},
			{"label": "...",                  "on_select": _vdbm_post_no_blessing_silence.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "Not everything returns."},
		{"speaker": "JEICOK", "text": "But some things still teach something when they are lost.", "choices": [
			{"label": "I am sorry.",                 "on_select": _vdbm_post_no_blessing_sorry.bind(es)},
			{"label": "I did not know what it was.", "on_select": _vdbm_post_no_blessing_did_not_know.bind(es)},
			{"label": "Do you hate me for that?",    "on_select": _vdbm_post_no_blessing_hate.bind(es)},
			{"label": "...",                         "on_select": _vdbm_post_no_blessing_silence.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _vdbm_post_no_blessing_sorry(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Lo sé."},
		{"speaker": "JEICOK", "text": "Y también sé que no todo daño nace de la crueldad."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "I know."},
		{"speaker": "JEICOK", "text": "And I also know not every wound is born from cruelty."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_post_no_blessing_did_not_know(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Ese es el modo más triste de perder algo."},
		{"speaker": "JEICOK", "text": "Antes de entender su nombre."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "That is the saddest way to lose something."},
		{"speaker": "JEICOK", "text": "Before understanding its name."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_post_no_blessing_hate(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "No."},
		{"speaker": "JEICOK", "text": "El odio no devuelve armaduras."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "No."},
		{"speaker": "JEICOK", "text": "Hatred does not bring armor back."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_post_no_blessing_silence(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "JEICOK", "text": "Puedes quedarte."},
		{"speaker": "JEICOK", "text": "El silencio también tiene lugar junto al fuego."},
	]
	var lines_en: Array = [
		{"speaker": "JEICOK", "text": "You can stay."},
		{"speaker": "JEICOK", "text": "Silence also has a place beside the fire."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# Fallback defensivo: discussion_done=true pero quest=0 y sin bring_armor

func _dlg_vdbm_fallback_pending(es: bool) -> Array:
	var steps_es: Array = [
		{"speaker": "JEICOK", "text": "Aún falta algo entre nosotros.", "choices": [
			{"label": "La armadura. Voy a por ella.",        "on_select": _vdbm_fallback_go_get_it.bind(es)},
			{"label": "¿De qué hablas?",                    "on_select": _vdbm_armor_question.bind(es)},
			{"label": "Varek no dejó solo una muerte detrás.", "on_select": _vdbm_armor_question.bind(es)},
			{"label": "...",                                "on_select": _vdbm_fallback_pending_close.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "JEICOK", "text": "There's still something unfinished between us.", "choices": [
			{"label": "The armor. I'll go get it.",           "on_select": _vdbm_fallback_go_get_it.bind(es)},
			{"label": "What do you mean?",                   "on_select": _vdbm_armor_question.bind(es)},
			{"label": "Varek didn't only leave a death behind.", "on_select": _vdbm_armor_question.bind(es)},
			{"label": "...",                                  "on_select": _vdbm_fallback_pending_close.bind(es)},
		]},
	]
	return steps_es if es else steps_en

func _vdbm_fallback_go_get_it(es: bool) -> void:
	DialogueManager.set_flag("bring_quince_armor_to_jeicok", true)
	var lines_es: Array = [{"speaker": "JEICOK", "text": "(asiente) Ya sé que la encontrarás."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "(nods) I know you'll find it."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _vdbm_fallback_pending_close(es: bool) -> void:
	var lines_es: Array = [{"speaker": "JEICOK", "text": "(asiente despacio) Está bien."}]
	var lines_en: Array = [{"speaker": "JEICOK", "text": "(nods slowly) That's alright."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)

