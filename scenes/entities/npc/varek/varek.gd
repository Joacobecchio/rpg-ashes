extends CharacterBody2D

# NPC → PASSIVE (aceptó trato, no ataca pero puede recibir daño)
#      → COMBAT (peleando) → DEAD
enum State { NPC, PASSIVE, COMBAT, DEAD }

const INTERACT_RANGE  := 80.0
const SPEED           := 85.0
const ATTACK_RANGE    := 52.0
const ATTACK_COOLDOWN := 2.2
const BAR_WIDTH       := 44.0
const BAR_HEIGHT      := 5.0
const KNOCKBACK_SPEED := 220.0
const KNOCKBACK_DECAY := 1800.0

var _state:        State = State.NPC
var hp:            int   = 180
var max_hp:        int   = 180
var atk:           int   = 18
var xp_reward:     int   = 100
var attack_timer:  float = 0.0
var _player_near:  bool  = false
var _knockback_vel: Vector2 = Vector2.ZERO

var _body_rect:   ColorRect
var _hp_bar_bg:   ColorRect
var _hp_bar_fill: ColorRect
var _prompt:      Label

func _ready() -> void:
	if DialogueManager.get_flag("varek_dead"):
		set_physics_process(false)
		visible = false
		queue_free()
		return
	_build_visuals()
	_build_prompt()
	if DialogueManager.get_flag("varek_deal_taken"):
		_state = State.PASSIVE
		add_to_group("enemy")
	else:
		add_to_group("npc")

func _build_visuals() -> void:
	_body_rect          = ColorRect.new()
	_body_rect.size     = Vector2(28, 36)
	_body_rect.position = Vector2(-14, -18)
	_body_rect.color    = Color(0.18, 0.14, 0.22)
	add_child(_body_rect)

	var cloak          := ColorRect.new()
	cloak.size          = Vector2(28, 12)
	cloak.position      = Vector2(-14, 10)
	cloak.color         = Color(0.12, 0.08, 0.18)
	add_child(cloak)

	var name_lbl         := Label.new()
	name_lbl.text         = "VAREK"
	name_lbl.position     = Vector2(-20, -34)
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.add_theme_color_override("font_color", Color(0.75, 0.55, 0.85))
	add_child(name_lbl)

	_hp_bar_bg          = ColorRect.new()
	_hp_bar_bg.size     = Vector2(BAR_WIDTH, BAR_HEIGHT)
	_hp_bar_bg.position = Vector2(-BAR_WIDTH * 0.5, -28.0)
	_hp_bar_bg.color    = Color(0.10, 0.08, 0.14)
	_hp_bar_bg.visible  = false
	add_child(_hp_bar_bg)

	_hp_bar_fill          = ColorRect.new()
	_hp_bar_fill.size     = Vector2(BAR_WIDTH, BAR_HEIGHT)
	_hp_bar_fill.position = Vector2(-BAR_WIDTH * 0.5, -28.0)
	_hp_bar_fill.color    = Color(0.62, 0.22, 0.72)
	_hp_bar_fill.visible  = false
	add_child(_hp_bar_fill)

func _build_prompt() -> void:
	_prompt          = Label.new()
	_prompt.text     = "[ F ]"
	_prompt.position = Vector2(-14, -48)
	_prompt.visible  = false
	_prompt.add_theme_font_size_override("font_size", 12)
	_prompt.add_theme_color_override("font_color", Color(0.98, 0.92, 0.55))
	add_child(_prompt)

func _physics_process(delta: float) -> void:
	match _state:
		State.NPC:
			_npc_tick()
		State.PASSIVE:
			# Si Jeicok ya murió, vuelve a ser interactuable para entregar la armadura
			if DialogueManager.get_flag("jeicok_dead"):
				_npc_tick()
		State.COMBAT:
			_combat_tick(delta)

func _npc_tick() -> void:
	if DialogueManager.is_active():
		_prompt.visible = false
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		_prompt.visible = false
		return
	_player_near    = global_position.distance_to(players[0].global_position) <= INTERACT_RANGE
	_prompt.visible = _player_near

func _combat_tick(delta: float) -> void:
	if _knockback_vel.length_squared() > 1.0:
		velocity = _knockback_vel
		move_and_slide()
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
		return
	var player := _get_player()
	if not player:
		return
	var dist: float = global_position.distance_to(player.global_position)
	attack_timer   -= delta
	if dist <= ATTACK_RANGE:
		velocity = Vector2.ZERO
		if attack_timer <= 0.0:
			attack_timer = ATTACK_COOLDOWN
			var kb_dir: Vector2 = (player.global_position - global_position).normalized()
			player.take_damage(atk, kb_dir)
	else:
		velocity = (player.global_position - global_position).normalized() * SPEED
		move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if not _player_near or DialogueManager.is_active():
		return
	if _state == State.NPC:
		_on_interact()
	elif _state == State.PASSIVE and DialogueManager.get_flag("jeicok_dead"):
		if DialogueManager.get_flag("varek_alliance"):
			_on_interact_path_e()
		else:
			_on_interact_reward()

# ── Diálogo principal — rama según si el jugador tiene la quest ────────────────

func _on_interact() -> void:
	var es:    bool = I18nManager.get_language() == "es"
	var quest: int  = DialogueManager.get_flag("jeicok_quest_state")
	if quest >= 1:
		if DialogueManager.get_flag("varek_quest_offer_refused") \
				and not DialogueManager.get_flag("varek_deal_taken") \
				and not DialogueManager.get_flag("varek_dead"):
			DialogueManager.show_sequence(_dlg_quest_offer_refused_resume(es))
		elif DialogueManager.get_flag("varek_met_quest"):
			DialogueManager.show_sequence(_dlg_quest_return(es))
		else:
			DialogueManager.set_flag("varek_met_quest", true)
			DialogueManager.show_sequence(_dlg_quest_approach(es))
	else:
		if DialogueManager.get_flag("varek_deal_refused") and not DialogueManager.get_flag("varek_deal_taken"):
			DialogueManager.show_sequence(_dlg_deal_refused_resume(es))
		elif DialogueManager.get_flag("varek_offer_available") and not DialogueManager.get_flag("varek_deal_taken"):
			DialogueManager.show_sequence(_resume_varek_offer(es))
		else:
			DialogueManager.show_sequence(_dlg_first_contact(es))

# ── Sin quest: Varek conduce la conversación, llega solo a Jeicok ─────────────

func _dlg_first_contact(es: bool) -> Array:
	var dlg_es: Array = [
		{"speaker": "VAREK", "text": "No esperaba visita."},
		{"speaker": "VAREK", "text": "¿Perdido, o llegaste hasta aquí con intención?", "choices": [
			{"label": "Vine explorando.",                    "on_select": _explore_response.bind(es)},
			{"label": "Eso no te incumbe.",                  "on_select": _not_your_business.bind(es)},
			{"label": "Buscaba respuestas.",                 "on_select": _seeking_answers.bind(es)},
			{"label": "Depende de lo que encuentre aquí.",   "on_select": _depends_here.bind(es)},
		]},
	]
	var dlg_en: Array = [
		{"speaker": "VAREK", "text": "I wasn't expecting visitors."},
		{"speaker": "VAREK", "text": "Lost, or did you make it here on purpose?", "choices": [
			{"label": "Just exploring.",              "on_select": _explore_response.bind(es)},
			{"label": "That's not your concern.",     "on_select": _not_your_business.bind(es)},
			{"label": "Looking for answers.",         "on_select": _seeking_answers.bind(es)},
			{"label": "Depends on what I find here.", "on_select": _depends_here.bind(es)},
		]},
	]
	return dlg_es if es else dlg_en

func _not_your_business(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Entonces sí viniste con intención."},
		{"speaker": "VAREK", "text": "La gente perdida suele hablar más.", "choices": [
			{"label": "¿Qué quieres de mí?",      "on_select": _deny_jeicok.bind(es)},
			{"label": "No vine a negociar.",       "on_select": _direct_attack.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Then you did come with purpose."},
		{"speaker": "VAREK", "text": "Lost people tend to talk more.", "choices": [
			{"label": "What do you want from me?",      "on_select": _deny_jeicok.bind(es)},
			{"label": "I didn't come to negotiate.",     "on_select": _direct_attack.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _seeking_answers(es: bool) -> void:
	var choices: Array = []
	if DialogueManager.get_flag("knows_quince"):
		choices.append({"label": "¿Qué pasó con el Quince?" if es else "What happened to the XV?",    "on_select": _answers_the_fifteen.bind(es)})
	else:
		choices.append({"label": "¿Qué pasó en este lugar?" if es else "What happened here?",          "on_select": _ask_what_happened_here.bind(es)})
	choices.append(    {"label": "¿Quiénes son esos guardias?" if es else "Who are those guards?",      "on_select": _ask_about_hollow_guards.bind(es)})
	if DialogueManager.get_flag("knows_quince"):
		choices.append({"label": "¿Quién eres tú realmente?" if es else "Who are you really?",         "on_select": _answers_who_are_you.bind(es)})
	else:
		choices.append({"label": "¿Por qué sigues aquí?" if es else "Why do you stay here?",           "on_select": _ask_why_varek_stays.bind(es)})
	if int(DialogueManager.get_flag("jeicok_talks")) > 0:
		choices.append({"label": "Vine por alguien de Valdrek." if es else "I came about someone from Valdrek.", "on_select": _came_for_someone_from_valdrek.bind(es)})
	else:
		choices.append({"label": "Ya escuché suficiente." if es else "I have heard enough.",            "on_select": _escalate_to_combat.bind(es)})
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Las respuestas cuestan." if es else "Answers have a cost."},
		{"speaker": "VAREK", "text": "A veces más que las preguntas." if es else "Sometimes more than the questions.", "choices": choices},
	])

func _answers_the_fifteen(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Una orden que eligió bien a unos y mal a otros."},
		{"speaker": "VAREK", "text": "Yo fui de los segundos."},
		{"speaker": "VAREK", "text": "Ya no cambio eso. Pero tengo algo más concreto que ofrecerte.", "choices": [
			{"label": "¿Qué tipo de oferta?",   "on_select": _deny_jeicok.bind(es)},
			{"label": "No me interesa.",          "on_select": _refuse_deal_soft.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "An order that chose right for some and wrong for others."},
		{"speaker": "VAREK", "text": "I was one of the wrong ones."},
		{"speaker": "VAREK", "text": "Can't change that. But I have something more concrete for you.", "choices": [
			{"label": "What kind of offer?",     "on_select": _deny_jeicok.bind(es)},
			{"label": "Not interested.",          "on_select": _refuse_deal_soft.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _answers_who_are_you(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Alguien que terminó en el lado equivocado de una deuda vieja."},
		{"speaker": "VAREK", "text": "No cambio eso. Pero todavía puedo saldar cuentas.", "choices": [
			{"label": "¿Cómo?",             "on_select": _deny_jeicok.bind(es)},
			{"label": "No me importa.",      "on_select": _refuse_deal_soft.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Someone who ended up on the wrong side of an old debt."},
		{"speaker": "VAREK", "text": "Can't undo that. But I can still settle accounts.", "choices": [
			{"label": "How?",               "on_select": _deny_jeicok.bind(es)},
			{"label": "I don't care.",       "on_select": _refuse_deal_soft.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _depends_here(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "(los guardias se tensan)"},
		{"speaker": "VAREK", "text": "Cuidado."},
		{"speaker": "VAREK", "text": "Hay hombres que pasan toda la vida buscando una razón para morir… y aun así se sorprenden cuando la encuentran.", "choices": [
			{"label": "Entonces terminemos esto.",           "on_select": _escalate_to_combat.bind(es)},
			{"label": "Ya escuché suficiente.",              "on_select": _escalate_to_combat.bind(es)},
			{"label": "Escucha lo que tienes que decir.",    "on_select": _deny_jeicok.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "(the guards tense)"},
		{"speaker": "VAREK", "text": "Careful."},
		{"speaker": "VAREK", "text": "Some men spend their whole lives looking for a reason to die… and still look surprised when they find one.", "choices": [
			{"label": "Then let's end this.",                "on_select": _escalate_to_combat.bind(es)},
			{"label": "I've heard enough.",                  "on_select": _escalate_to_combat.bind(es)},
			{"label": "Say what you have to say.",           "on_select": _deny_jeicok.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _escalate_to_combat(es: bool) -> void:
	var lines_es: Array = [{"speaker": "VAREK", "text": "(asiente) Bien. Así sea."}]
	var lines_en: Array = [{"speaker": "VAREK", "text": "(nods) Fine. So be it."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_start_combat, CONNECT_ONE_SHOT)

func _explore_response(es: bool) -> void:
	# Varek sondea — pregunta por Valdrek para ver si el jugador está conectado al Quince
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Explorador. Bien."},
		{"speaker": "VAREK", "text": "¿Pasaste por Valdrek antes de llegar aquí?", "choices": [
			{"label": "Sí, pasé por ahí.",   "on_select": _came_from_valdrek.bind(es)},
			{"label": "No, vine directo.",    "on_select": _no_valdrek_response.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Explorer. Good."},
		{"speaker": "VAREK", "text": "Did you pass through Valdrek before getting here?", "choices": [
			{"label": "Yes, I came through there.", "on_select": _came_from_valdrek.bind(es)},
			{"label": "No, came straight here.",    "on_select": _no_valdrek_response.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _came_from_valdrek(es: bool) -> void:
	# Varek saca su conclusión — pregunta por Jeicok
	# Las opciones del jugador dependen de si alguna vez habló con Jeicok
	var knows_jeicok: bool = int(DialogueManager.get_flag("jeicok_talks")) > 0

	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Valdrek. Claro."},
		{"speaker": "VAREK", "text": "Entonces seguramente cruzaste con un hombre. Viejo, tranquilo, siempre en movimiento. ¿Jeicok?"},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Valdrek. Of course."},
		{"speaker": "VAREK", "text": "Then you must have crossed paths with someone. Old man, calm, always moving around. Jeicok?"},
	]

	# Opciones de respuesta — condicionales según si conocen a Jeicok
	var react_es: Dictionary = {"speaker": "VAREK", "text": "¿Jeicok? No sé de quién hablas. ¿Quién es?", "choices": [
		{"label": "No sé quién es.",         "on_select": _deny_jeicok.bind(es)},
		{"label": "Vine a matarte.",          "on_select": _direct_attack.bind(es)},
	]}
	var react_en: Dictionary = {"speaker": "VAREK", "text": "Jeicok? I don't know who you're talking about. Who is that?", "choices": [
		{"label": "I have no idea who that is.", "on_select": _deny_jeicok.bind(es)},
		{"label": "I came to kill you.",         "on_select": _direct_attack.bind(es)},
	]}

	if knows_jeicok:
		react_es = {"speaker": "VAREK", "text": "¿Jeicok? No sé de quién hablas. ¿Quién es?", "choices": [
			{"label": "No sé quién es.",          "on_select": _deny_jeicok.bind(es)},
			{"label": "Sí, lo conozco.",           "on_select": _confirm_jeicok.bind(es)},
			{"label": "Vine a matarte.",           "on_select": _direct_attack.bind(es)},
		]}
		react_en = {"speaker": "VAREK", "text": "Jeicok? I don't know who you're talking about. Who is that?", "choices": [
			{"label": "I have no idea who that is.", "on_select": _deny_jeicok.bind(es)},
			{"label": "Yes, I know him.",            "on_select": _confirm_jeicok.bind(es)},
			{"label": "I came to kill you.",         "on_select": _direct_attack.bind(es)},
		]}

	var full_es: Array = lines_es + [react_es]
	var full_en: Array = lines_en + [react_en]
	DialogueManager.show_sequence(full_es if es else full_en)

func _deny_jeicok(es: bool) -> void:
	# El jugador dice que no sabe quién es — Varek igual hace la oferta, más neutral
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Bien. Menos historia entonces."},
		{"speaker": "VAREK", "text": "Hay un hombre en Valdrek al que necesito sacar del camino. Quinientas monedas por el trabajo. Sin preguntas.", "gold": 500, "choices": [
			{"label": "¿Quién?",         "on_select": _ask_who.bind(es)},
			{"label": "No me interesa.", "on_select": _refuse_deal_soft.bind(es)},
			{"label": "De acuerdo.",     "on_select": _accept_deal.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Good. Less history that way."},
		{"speaker": "VAREK", "text": "There's a man in Valdrek I need out of the picture. Five hundred coins for the job. No questions.", "gold": 500, "choices": [
			{"label": "Who?",            "on_select": _ask_who.bind(es)},
			{"label": "Not interested.", "on_select": _refuse_deal_soft.bind(es)},
			{"label": "Agreed.",         "on_select": _accept_deal.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _ask_who(es: bool) -> void:
	# Varek revela el nombre — ahora el jugador sabe quién es Jeicok
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Jeicok. Del Quince. Viejo, inofensivo en apariencia. Nada inofensivo en realidad."},
		{"speaker": "VAREK", "text": "¿Cambia algo?", "choices": [
			{"label": "No me interesa.", "on_select": _refuse_deal_soft.bind(es)},
			{"label": "De acuerdo.",     "on_select": _accept_deal.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Jeicok. Of the XV. Old, harmless-looking. Not harmless at all."},
		{"speaker": "VAREK", "text": "Does that change anything?", "choices": [
			{"label": "Not interested.", "on_select": _refuse_deal_soft.bind(es)},
			{"label": "Agreed.",         "on_select": _accept_deal.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _confirm_jeicok(es: bool) -> void:
	# El jugador admite que conoce a Jeicok — Varek saca su conclusión
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Claro que lo conoces."},
		{"speaker": "VAREK", "text": "¿Te mandó él, o viniste por tu cuenta y él es solo un nombre que usas para ver cómo reacciono?"},
		{"speaker": "VAREK", "text": "No importa. Ya sé todo lo que necesito saber."},
		{"speaker": "VAREK", "text": "Quinientas monedas si ese hombre desaparece de Valdrek. La oferta es la misma sea quien sea que te mandó.", "gold": 500, "choices": [
			{"label": "¿Por qué Jeicok?", "on_select": _ask_why.bind(es)},
			{"label": "No.",              "on_select": _refuse_deal_soft.bind(es)},
			{"label": "De acuerdo.",      "on_select": _accept_deal.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Of course you know him."},
		{"speaker": "VAREK", "text": "Did he send you, or did you come on your own and he's just a name you drop to see how I react?"},
		{"speaker": "VAREK", "text": "Doesn't matter. I already know everything I need to."},
		{"speaker": "VAREK", "text": "Five hundred coins if that man disappears from Valdrek. Same offer, whoever sent you.", "gold": 500, "choices": [
			{"label": "Why Jeicok?", "on_select": _ask_why.bind(es)},
			{"label": "No.",         "on_select": _refuse_deal_soft.bind(es)},
			{"label": "Agreed.",     "on_select": _accept_deal.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# ── Sin quest: "No, vine directo" — Varek mide al jugador antes de la oferta ─

func _no_valdrek_response(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No." if es else "No."},
		{"speaker": "VAREK", "text": "Entonces todavía puedes fingir que esto no tiene nada que ver contigo." if es else "Then you can still pretend this has nothing to do with you.", "choices": [
			{"label": "Solo estoy explorando." if es else "I am only exploring.",                    "on_select": _no_valdrek_exploring.bind(es)},
			{"label": "¿Qué tiene Valdrek?" if es else "What is wrong with Valdrek?",               "on_select": _no_valdrek_about_valdrek.bind(es)},
			{"label": "No vine por tus rencores." if es else "I did not come for your grudges.",    "on_select": _no_valdrek_grudges.bind(es)},
			{"label": "Eso no responde mi pregunta." if es else "That does not answer my question.", "on_select": _no_valdrek_not_answering.bind(es)},
		]},
	])

func _no_valdrek_exploring(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Explorar es una palabra limpia." if es else "Exploring is a clean word."},
		{"speaker": "VAREK", "text": "Los vivos la usan cuando todavía creen que pueden mirar algo sin quedar marcados." if es else "The living use it when they still believe they can look at something without getting marked.", "choices": [
			{"label": "¿Marcado por qué?" if es else "Marked by what?",                                              "on_select": _no_valdrek_exploring_marked.bind(es)},
			{"label": "No me interesa tu historia." if es else "I am not interested in your story.",                 "on_select": _end_varek_conversation.bind(es)},
			{"label": "Hablas demasiado para alguien que vive solo." if es else "You talk too much for someone who lives alone.", "on_select": _no_valdrek_exploring_alone.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",                                    "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _no_valdrek_exploring_marked(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Por Valdrek." if es else "By Valdrek."},
		{"speaker": "VAREK", "text": "Por el norte." if es else "By the north."},
		{"speaker": "VAREK", "text": "Por los hombres que creen que olvidar es lo mismo que sanar." if es else "By men who believe forgetting is the same as healing."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_exploring_alone(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Los muertos son malos conversadores." if es else "The dead are poor conversationalists."},
		{"speaker": "VAREK", "text": "Uno termina hablando con quien llega." if es else "You end up talking to whoever shows up."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_about_valdrek(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Valdrek tiene memoria selectiva." if es else "Valdrek has a selective memory."},
		{"speaker": "VAREK", "text": "Guarda estatuas para unos." if es else "It keeps statues for some."},
		{"speaker": "VAREK", "text": "Silencio para otros." if es else "Silence for others.", "choices": [
			{"label": "¿Y tú eres de los otros?" if es else "And you are one of the others?",           "on_select": _no_valdrek_valdrek_others.bind(es)},
			{"label": "¿Quién te silenció?" if es else "Who silenced you?",                             "on_select": _no_valdrek_valdrek_silenced.bind(es)},
			{"label": "¿Qué quieres de mí?" if es else "What do you want from me?",                    "on_select": _show_unknown_offer.bind(es)},
			{"label": "No vine a hablar de ciudades." if es else "I did not come to talk about cities.", "on_select": _no_valdrek_no_cities.bind(es)},
		]},
	])

func _no_valdrek_valdrek_others(es: bool) -> void:
	DialogueManager.set_flag("knows_quince", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Fui muchas cosas." if es else "I was many things."},
		{"speaker": "VAREK", "text": "Hasta que una casa decidió qué partes de mí merecían seguir vivas." if es else "Until a house decided which parts of me deserved to keep living."},
		{"speaker": "VAREK", "text": "La llamaban el Quince." if es else "They called it the XV."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_valdrek_silenced(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Un hombre que todavía debe dormir cerca de una fogata." if es else "A man who still has to sleep near a fire."},
		{"speaker": "VAREK", "text": "Jeicok." if es else "Jeicok."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_no_cities(es: bool) -> void:
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No." if es else "No."},
		{"speaker": "VAREK", "text": "Pero las ciudades viejas hablan aunque nadie les pregunte." if es else "But old cities speak even when no one asks."},
	])

func _no_valdrek_grudges(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Entonces viniste al lugar equivocado." if es else "Then you came to the wrong place."},
		{"speaker": "VAREK", "text": "Aquí hasta las piedras recuerdan quién las dejó arder." if es else "Here even the stones remember who left them to burn.", "choices": [
			{"label": "¿Quién las dejó arder?" if es else "Who left them to burn?",                "on_select": _no_valdrek_grudges_arson.bind(es)},
			{"label": "Eso no es asunto mío." if es else "That is none of my concern.",            "on_select": _no_valdrek_not_my_concern.bind(es)},
			{"label": "Parece que quieres usarme." if es else "It sounds like you want to use me.", "on_select": _no_valdrek_uses_me.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",                   "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _no_valdrek_grudges_arson(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Jeicok." if es else "Jeicok."},
		{"speaker": "VAREK", "text": "Y si no conoces ese nombre, Valdrek todavía no terminó contigo." if es else "And if you do not know that name, Valdrek is not done with you yet."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_not_my_concern(es: bool) -> void:
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Todavía no." if es else "Not yet."},
		{"speaker": "VAREK", "text": "Pero los asuntos viejos tienen hambre. Siempre encuentran manos nuevas." if es else "But old business is hungry. It always finds new hands."},
	])

func _no_valdrek_uses_me(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Claro." if es else "Of course."},
		{"speaker": "VAREK", "text": "La diferencia es que yo lo digo antes de hacerlo." if es else "The difference is I say so before doing it."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_not_answering(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No." if es else "No."},
		{"speaker": "VAREK", "text": "Pero te dice algo más útil." if es else "But it tells you something more useful."},
		{"speaker": "VAREK", "text": "Todavía estás a tiempo de no hacer preguntas mejores." if es else "You are still in time to avoid asking better questions.", "choices": [
			{"label": "Entonces haré una." if es else "Then I will ask one.",         "on_select": _no_valdrek_question.bind(es)},
			{"label": "¿Qué escondes aquí?" if es else "What are you hiding here?",  "on_select": _no_valdrek_hides.bind(es)},
			{"label": "No me das miedo." if es else "You do not frighten me.",        "on_select": _no_valdrek_no_fear.bind(es)},
			{"label": "Me voy." if es else "I am leaving.",                          "on_select": _end_varek_conversation.bind(es)},
		]},
	])

func _no_valdrek_question(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Bien." if es else "Good."},
		{"speaker": "VAREK", "text": "Pregunta por qué un hombre sigue esperando a otro durante tantos años." if es else "Ask why a man keeps waiting for another for so many years.", "choices": [
			{"label": "¿A quién esperas?" if es else "Who are you waiting for?",   "on_select": _no_valdrek_question_who.bind(es)},
			{"label": "¿Por qué lo esperas?" if es else "Why do you wait for him?", "on_select": _no_valdrek_question_why.bind(es)},
			{"label": "Eso suena patético." if es else "That sounds pathetic.",     "on_select": _no_valdrek_question_pathetic.bind(es)},
			{"label": "No quiero saberlo." if es else "I do not want to know.",     "on_select": _end_varek_conversation.bind(es)},
		]},
	])

func _no_valdrek_question_who(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Jeicok." if es else "Jeicok."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_question_why(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Porque algunas heridas no cierran hasta que quien las abrió se atreve a mirarlas." if es else "Because some wounds do not close until the one who opened them dares to look at them."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_question_pathetic(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Sí." if es else "Yes."},
		{"speaker": "VAREK", "text": "Sobrevivir demasiado suele serlo." if es else "Surviving too long tends to be."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_hides(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Nada que hayas venido a buscar." if es else "Nothing you came looking for."},
		{"speaker": "VAREK", "text": "Y eso debería preocuparte más que lo que hay." if es else "And that should worry you more than what is here."},
	] + _offer_deal_unknown_connection(es))

func _no_valdrek_no_fear(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No estoy intentando darte miedo." if es else "I am not trying to frighten you."},
		{"speaker": "VAREK", "text": "Eso sería un desperdicio de los dos." if es else "That would be a waste of both of us."},
	] + _offer_deal_unknown_connection(es))

func _ask_why(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Vieja historia. El Quince y yo no terminamos bien."},
		{"speaker": "VAREK", "text": "Mis razones son mías. El dinero es tuyo. ¿Alcanza eso?", "choices": [
			{"label": "No.",         "on_select": _refuse_deal_soft.bind(es)},
			{"label": "De acuerdo.", "on_select": _accept_deal.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Old story. The XV and I didn't end well."},
		{"speaker": "VAREK", "text": "My reasons are mine. The money is yours. Is that enough?", "choices": [
			{"label": "No.",     "on_select": _refuse_deal_soft.bind(es)},
			{"label": "Agreed.", "on_select": _accept_deal.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _direct_attack(es: bool) -> void:
	var lines_es: Array = [{"speaker": "VAREK", "text": "...Directo. Está bien. Que sea así entonces."}]
	var lines_en: Array = [{"speaker": "VAREK", "text": "...Direct. Fine. Then let it be that way."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_start_combat, CONNECT_ONE_SHOT)

# ── Sin quest: path "alguien de Valdrek" ─────────────────────────────────────

func _came_for_someone_from_valdrek(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Alguien." if es else "Someone."},
		{"speaker": "VAREK", "text": "Valdrek no suele enviar personas.\nEnvía deudas con piernas." if es else "Valdrek does not usually send people.\nIt sends debts with legs.", "choices": [
			{"label": "No dije que me enviaran." if es else "I did not say I was sent.",   "on_select": _valdrek_someone_not_sent.bind(es)},
			{"label": "Un viejo habló de ti." if es else "An old man spoke of you.",       "on_select": _valdrek_someone_old_man.bind(es)},
			{"label": "Busco la verdad." if es else "I am looking for the truth.",         "on_select": _valdrek_someone_truth.bind(es)},
			{"label": "Eso no te incumbe." if es else "That is none of your concern.",     "on_select": _valdrek_someone_defensive.bind(es)},
		]},
	])

func _end_varek_conversation(es: bool) -> void:
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Entonces sigue caminando." if es else "Then keep walking."},
		{"speaker": "VAREK", "text": "Pero no finjas que el norte no te dijo nada." if es else "But do not pretend the north told you nothing."},
	])

func _resume_varek_offer(es: bool) -> Array:
	return [
		{"speaker": "VAREK", "text": "Volviste." if es else "You came back."},
		{"speaker": "VAREK", "text": "Entonces el norte sí te dejó algo dando vueltas." if es else "So the north did leave something turning in your head."},
		{"choices": [
			{"label": "Háblame del viejo." if es else "Tell me about the old man.",       "on_select": _resume_deal_by_connection.bind(es)},
			{"label": "Quiero escuchar tu trato." if es else "I want to hear your deal.", "on_select": _resume_deal_by_connection.bind(es)},
			{"label": "No vine a negociar." if es else "I did not come to negotiate.",    "on_select": _escalate_to_combat.bind(es)},
			{"label": "Solo estaba de paso." if es else "I was just passing through.",    "on_select": _end_varek_conversation.bind(es)},
		]},
	]

# ── Retorno tras rechazo del trato ───────────────────────────────────────────

func _dlg_deal_refused_resume(es: bool) -> Array:
	return [
		{"speaker": "VAREK", "text": "Volviste." if es else "You came back."},
		{"speaker": "VAREK", "text": "Dime que no es solo para gastar más aire." if es else "Tell me it is not just to waste more air.", "choices": [
			{"label": "Acepto el trato." if es else "I accept the deal.",               "on_select": _deal_refused_accept.bind(es)},
			{"label": "No." if es else "No.",                                           "on_select": _deal_refused_no.bind(es)},
			{"label": "¿Por qué no lo haces tú?" if es else "Why not do it yourself?",  "on_select": _deal_refused_why_not_short.bind(es)},
			{"label": "Solo quería respuestas." if es else "I only wanted answers.",    "on_select": _deal_refused_only_answers.bind(es)},
		]},
	]

func _deal_refused_accept(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Sabía que volverías por el oro." if es else "I knew you would come back for the gold."},
		{"speaker": "VAREK", "text": "Todos tardan distinto en admitir su precio." if es else "Everyone takes different time to admit their price."},
	])
	DialogueManager.dialogue_ended.connect(func(): _accept_deal(es), CONNECT_ONE_SHOT)

func _deal_refused_no(es: bool) -> void:
	var variants_es: Array = [
		[{"speaker": "VAREK", "text": "Bah."}, {"speaker": "VAREK", "text": "Pierdo el tiempo contigo."}],
		[{"speaker": "VAREK", "text": "Entonces vete."}, {"speaker": "VAREK", "text": "El norte no necesita otro cuerpo indeciso."}],
		[{"speaker": "VAREK", "text": "Sigues respirando dudas."}, {"speaker": "VAREK", "text": "Qué desperdicio."}],
		[{"speaker": "VAREK", "text": "Vuelve cuando el hambre pese más que la moral."}],
	]
	var variants_en: Array = [
		[{"speaker": "VAREK", "text": "Hah."}, {"speaker": "VAREK", "text": "I am wasting my time with you."}],
		[{"speaker": "VAREK", "text": "Then go."}, {"speaker": "VAREK", "text": "The north does not need another indecisive body."}],
		[{"speaker": "VAREK", "text": "Still breathing doubts."}, {"speaker": "VAREK", "text": "What a waste."}],
		[{"speaker": "VAREK", "text": "Come back when hunger weighs more than morals."}],
	]
	DialogueManager.show_sequence(variants_es[randi() % 4] if es else variants_en[randi() % 4])

func _deal_refused_why_not_short(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Ya respondí algo parecido." if es else "I already answered something like that."},
		{"speaker": "VAREK", "text": "Jeicok me conoce. Tú todavía eres una sombra útil." if es else "Jeicok knows me. You are still a useful shadow.", "choices": [
			{"label": "Hablas como si fuera débil." if es else "You speak as if I am weak.", "on_select": _why_not_my_power.bind(es)},
			{"label": "Entonces acepto." if es else "Then I accept.",                       "on_select": _why_not_accept.bind(es)},
			{"label": "No seré tu herramienta." if es else "I will not be your tool.",      "on_select": _deal_refused_no_tool.bind(es)},
			{"label": "Me voy." if es else "I am leaving.",                                 "on_select": _refuse_soft_leave.bind(es)},
		]},
	])

func _deal_refused_no_tool(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Entonces no sirves." if es else "Then you are useless."},
	])

func _deal_refused_only_answers(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Ya te di una." if es else "I already gave you one."},
		{"speaker": "VAREK", "text": "Jeicok." if es else "Jeicok."},
		{"speaker": "VAREK", "text": "Todo lo demás está enterrado bajo ese nombre." if es else "Everything else is buried under that name.", "choices": [
			{"label": "Acepto." if es else "I accept.",                              "on_select": _accept_deal.bind(es)},
			{"label": "No." if es else "No.",                                        "on_select": _deal_refused_no.bind(es)},
			{"label": "Entonces iré a verlo." if es else "Then I will go see him.",  "on_select": _deal_refused_go_see.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",    "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _deal_refused_go_see(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Hazlo." if es else "Do it."},
		{"speaker": "VAREK", "text": "Pregúntale por el Bastión." if es else "Ask him about the Bastion."},
		{"speaker": "VAREK", "text": "Mira cuánto tarda en elegir sus palabras." if es else "Watch how long he takes to choose his words."},
	])

func _resume_deal_by_connection(es: bool) -> void:
	if DialogueManager.get_flag("varek_knows_jeicok_connection"):
		DialogueManager.show_sequence(_offer_deal_known_connection(es))
	else:
		DialogueManager.show_sequence(_offer_deal_unknown_connection(es))

func _offer_deal_known_connection(es: bool) -> Array:
	return [
		{"speaker": "VAREK", "text": "Entonces ya sabes qué nombre trae el viento." if es else "Then you already know the name the wind carries."},
		{"speaker": "VAREK", "text": "Jeicok."},
		{"speaker": "VAREK", "text": "Quinientas monedas." if es else "Five hundred coins."},
		{"speaker": "VAREK", "text": "Vuelve a Valdrek. Haz que el viejo deje de respirar." if es else "Return to Valdrek. Make the old man stop breathing."},
		{"choices": [
			{"label": "Acepto." if es else "I accept.",                                    "on_select": _accept_deal.bind(es)},
			{"label": "No mato ancianos." if es else "I do not kill old men.",             "on_select": _refuse_deal_soft.bind(es)},
			{"label": "¿Por qué no lo haces tú?" if es else "Why not do it yourself?",    "on_select": _why_not_kill_jeicok_yourself.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",          "on_select": _escalate_to_combat.bind(es)},
		]},
	]

func _offer_deal_unknown_connection(es: bool) -> Array:
	DialogueManager.set_flag("knows_jeicok_name", true)
	return [
		{"speaker": "VAREK", "text": "Buscas respuestas." if es else "You are looking for answers."},
		{"speaker": "VAREK", "text": "Yo tengo una." if es else "I have one."},
		{"speaker": "VAREK", "text": "Hay un viejo en Valdrek. Jeicok." if es else "There is an old man in Valdrek. Jeicok."},
		{"speaker": "VAREK", "text": "Quinientas monedas si deja de respirar." if es else "Five hundred coins if he stops breathing."},
		{"choices": [
			{"label": "¿Quién es Jeicok?" if es else "Who is Jeicok?",            "on_select": _who_is_jeicok_from_varek.bind(es)},
			{"label": "Acepto." if es else "I accept.",                            "on_select": _accept_deal.bind(es)},
			{"label": "No vine por eso." if es else "I did not come for that.",    "on_select": _refuse_deal_soft.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",  "on_select": _escalate_to_combat.bind(es)},
		]},
	]

func _why_not_you(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Porque Jeicok me conoce." if es else "Because Jeicok knows me."},
		{"speaker": "VAREK", "text": "Si me ve venir, desaparece." if es else "If he sees me coming, he vanishes."},
		{"speaker": "VAREK", "text": "O peor." if es else "Or worse."},
		{"speaker": "VAREK", "text": "Me espera." if es else "He waits for me."},
		{"choices": [
			{"label": "Acepto." if es else "I accept.",                             "on_select": _accept_deal.bind(es)},
			{"label": "No mato ancianos." if es else "I do not kill old men.",      "on_select": _refuse_deal_soft.bind(es)},
			{"label": "Necesito pensarlo." if es else "I need to think about it.",  "on_select": _end_varek_conversation.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",   "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _who_is_jeicok_from_varek(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Si no lo sabes, mejor así." if es else "If you do not know, better that way."},
		{"speaker": "VAREK", "text": "Pero tarde o temprano Valdrek te va a poner su nombre delante." if es else "But sooner or later, Valdrek will put his name in front of you."},
		{"speaker": "VAREK", "text": "Cuando lo haga, recuerda esto: los buenos hombres también dejan muertos detrás." if es else "When it does, remember this: good men leave dead behind them too."},
		{"choices": [
			{"label": "Acepto el trato." if es else "I accept the deal.",                     "on_select": _accept_deal.bind(es)},
			{"label": "No vine a matar a nadie." if es else "I did not come to kill anyone.", "on_select": _refuse_deal_soft.bind(es)},
			{"label": "Necesito pensarlo." if es else "I need to think about it.",            "on_select": _end_varek_conversation.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",             "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _valdrek_someone_not_sent(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No."},
		{"speaker": "VAREK", "text": "Pero elegiste una palabra demasiado cómoda." if es else "But you chose a word too comfortable."},
		{"speaker": "VAREK", "text": "Alguien." if es else "Someone."},
		{"choices": [
			{"label": "Solo quiero respuestas." if es else "I only want answers.",   "on_select": _show_unknown_offer.bind(es)},
			{"label": "Quizá sí me enviaron." if es else "Maybe I was sent.",        "on_select": _set_connection_and_show_known_offer.bind(es)},
			{"label": "No voy a decir más." if es else "I will say no more.",        "on_select": _end_varek_conversation.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",    "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _valdrek_someone_old_man(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Un viejo." if es else "An old man."},
		{"speaker": "VAREK", "text": "Hay muchos viejos en Valdrek." if es else "There are many old men in Valdrek."},
		{"speaker": "VAREK", "text": "Pero solo uno sigue creyendo que sus palabras llegan tan al norte." if es else "But only one still believes his words reach this far north."},
		{"choices": [
			{"label": "Jeicok.",                                                          "on_select": _set_connection_and_show_known_offer.bind(es)},
			{"label": "No dije su nombre." if es else "I did not say his name.",          "on_select": _set_connection_and_show_known_offer.bind(es)},
			{"label": "¿Quién es Jeicok?" if es else "Who is Jeicok?",                   "on_select": _who_is_jeicok_from_varek.bind(es)},
			{"label": "¿Te molesta?" if es else "Does it bother you?",                   "on_select": _jeicok_bothers_varek.bind(es)},
		]},
	])

func _valdrek_someone_truth(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Entonces empieza por no creerle a Valdrek." if es else "Then start by not believing Valdrek."},
		{"speaker": "VAREK", "text": "Las ciudades viejas no mienten con palabras.\nMienten con estatuas, nombres y silencios." if es else "Old cities do not lie with words.\nThey lie with statues, names, and silences."},
		{"choices": [
			{"label": "¿Y tú no mientes?" if es else "And you do not lie?",                              "on_select": _truth_varek_lies.bind(es)},
			{"label": "¿Qué oculta Valdrek?" if es else "What does Valdrek hide?",                       "on_select": _truth_what_valdrek_hides.bind(es)},
			{"label": "¿Qué tiene que ver Jeicok?" if es else "What does Jeicok have to do with this?",  "on_select": _truth_jeicok_connection.bind(es)},
			{"label": "Solo quiero escuchar tu versión." if es else "I only want to hear your version.", "on_select": _truth_varek_version.bind(es)},
		]},
	])

func _valdrek_someone_defensive(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Entonces sí viniste por alguien." if es else "Then you did come for someone."},
		{"speaker": "VAREK", "text": "Los que vienen por nada no cuidan tanto sus respuestas." if es else "People who come for nothing do not guard their answers so carefully."},
		{"choices": [
			{"label": "No voy a darte nombres." if es else "I will give you no names.",                              "on_select": _end_varek_conversation.bind(es)},
			{"label": "Quizá vine por ti." if es else "Maybe I came for you.",                                       "on_select": _escalate_to_combat.bind(es)},
			{"label": "Solo quería saber qué escondía este lugar." if es else "I only wanted to know what this place hides.", "on_select": _show_unknown_offer.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",                                    "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _show_unknown_offer(es: bool) -> void:
	DialogueManager.show_sequence(_offer_deal_unknown_connection(es))

func _set_connection_and_show_known_offer(es: bool) -> void:
	DialogueManager.set_flag("varek_knows_jeicok_connection", true)
	DialogueManager.show_sequence(_offer_deal_known_connection(es))

func _jeicok_bothers_varek(es: bool) -> void:
	DialogueManager.set_flag("varek_knows_jeicok_connection", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Me cansa." if es else "It tires me."},
		{"speaker": "VAREK", "text": "El odio al menos tiene fuerza.\nLo de Jeicok siempre fue peor." if es else "Hatred at least has strength.\nJeicok's thing was always worse."},
		{"speaker": "VAREK", "text": "Esperanza." if es else "Hope."},
	] + _offer_deal_known_connection(es))

func _truth_varek_lies(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Claro que miento." if es else "Of course I lie."},
		{"speaker": "VAREK", "text": "La diferencia es que yo no construí una casa sobre mi mentira." if es else "The difference is that I did not build a house on my lie."},
		{"speaker": "VAREK", "text": "Pero si viniste buscando una verdad, te voy a dar una tarea." if es else "But if you came looking for a truth, I will give you a task."},
	] + _offer_deal_unknown_connection(es))

func _truth_what_valdrek_hides(es: bool) -> void:
	DialogueManager.set_flag("varek_knows_jeicok_connection", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "A los que no entran en sus canciones." if es else "Those who do not fit in its songs."},
		{"speaker": "VAREK", "text": "A los que quedaron del otro lado de la puerta." if es else "Those left on the other side of the door."},
		{"speaker": "VAREK", "text": "Jeicok sabe de puertas." if es else "Jeicok knows about doors."},
	] + _offer_deal_known_connection(es))

func _truth_jeicok_connection(es: bool) -> void:
	DialogueManager.set_flag("varek_knows_jeicok_connection", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Más de lo que él se atrevería a decirte." if es else "More than he would dare tell you."},
	] + _offer_deal_known_connection(es))

func _truth_varek_version(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Mi versión no limpia nada." if es else "My version cleans nothing."},
		{"speaker": "VAREK", "text": "Pero al menos no finge que la sangre era necesaria." if es else "But at least it does not pretend the blood was necessary."},
		{"speaker": "VAREK", "text": "Y ahora que escuchaste suficiente, hablemos claro." if es else "And now that you have heard enough, let us speak plainly."},
	] + _offer_deal_unknown_connection(es))

# ── Sin quest: sub-ramas sin conocimiento (¿qué pasó aquí / guardias / por qué stays) ──

func _ask_what_happened_here(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Ruinas." if es else "Ruins."},
		{"speaker": "VAREK", "text": "Siempre hubo algo aquí. Antes tenía nombre. Ahora tiene guardias." if es else "Something was always here. It had a name once. Now it has guards."},
		{"choices": [
			{"label": "¿Tiene que ver con Valdrek?" if es else "Does this have to do with Valdrek?", "on_select": _place_valdrek_link.bind(es)},
			{"label": "¿Alguien lo destruyó?" if es else "Did someone destroy it?",                  "on_select": _place_erased.bind(es)},
			{"label": "No es asunto mío." if es else "It is not my concern.",                        "on_select": _place_no_grudges.bind(es)},
		]},
	])

func _place_valdrek_link(es: bool) -> void:
	DialogueManager.set_flag("knows_quince", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Todo termina en Valdrek." if es else "Everything ends in Valdrek."},
		{"speaker": "VAREK", "text": "Este lugar sirvió a una orden. La llamaban el Quince." if es else "This place served an order. They called it the XV."},
		{"speaker": "VAREK", "text": "Yo fui parte de eso. Ya no." if es else "I was part of that. Not anymore."},
	] + _offer_deal_unknown_connection(es))

func _place_erased(es: bool) -> void:
	DialogueManager.set_flag("knows_quince", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No." if es else "No."},
		{"speaker": "VAREK", "text": "Las órdenes no se destruyen. Se pudren desde adentro." if es else "Orders do not get destroyed. They rot from the inside."},
		{"speaker": "VAREK", "text": "Esta era la Casa del Quince. Y yo era parte de ella." if es else "This was the House of the XV. And I was part of it."},
		{"speaker": "VAREK", "text": "Eso ya no cambia." if es else "That does not change anymore."},
	] + _offer_deal_unknown_connection(es))

func _place_no_grudges(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Bien." if es else "Good."},
		{"speaker": "VAREK", "text": "Entonces no te trajo ningún nombre." if es else "Then no name brought you here."},
		{"speaker": "VAREK", "text": "Igual voy a darte uno." if es else "I will give you one anyway."},
	] + _offer_deal_unknown_connection(es))

func _ask_about_hollow_guards(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Soldados." if es else "Soldiers."},
		{"speaker": "VAREK", "text": "O lo que queda de ellos cuando ya no tienen nada por lo que luchar." if es else "Or what remains of them when they have nothing left to fight for."},
		{"choices": [
			{"label": "¿Te son leales?" if es else "Are they loyal to you?",       "on_select": _guards_loyalty.bind(es)},
			{"label": "¿Están muertos?" if es else "Are they dead?",               "on_select": _guards_dead.bind(es)},
			{"label": "¿Qué les hiciste?" if es else "What did you do to them?",   "on_select": _guards_what_did_you_do.bind(es)},
		]},
	])

func _guards_loyalty(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No." if es else "No."},
		{"speaker": "VAREK", "text": "Los leales son los que eligen. Estos ya no eligen." if es else "The loyal are those who choose. These ones no longer choose."},
		{"speaker": "VAREK", "text": "Pero hacen lo que hace falta." if es else "But they do what needs doing."},
	] + _offer_deal_unknown_connection(es))

func _guards_dead(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "(pausa)" if es else "(pause)"},
		{"speaker": "VAREK", "text": "Depende de lo que llames muerte." if es else "Depends on what you call death."},
		{"speaker": "VAREK", "text": "Yo también me hice esa pregunta una vez." if es else "I asked myself that question once."},
	] + _offer_deal_unknown_connection(es))

func _guards_what_did_you_do(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Nada que no me hubieran pedido ellos primero." if es else "Nothing they did not ask of me first."},
		{"speaker": "VAREK", "text": "Algunos hombres prefieren seguir de pie aunque no quede nada de ellos." if es else "Some men prefer to keep standing even when nothing is left of them."},
		{"speaker": "VAREK", "text": "Yo les cumplí el deseo." if es else "I honored that wish."},
	] + _offer_deal_unknown_connection(es))

func _ask_why_varek_stays(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "¿Eso preguntas?" if es else "That is what you ask?"},
		{"speaker": "VAREK", "text": "Nadie se queda en las ruinas por gusto." if es else "Nobody stays in ruins by choice."},
		{"choices": [
			{"label": "Es un castigo." if es else "It is a punishment.",                           "on_select": _stays_punishment.bind(es)},
			{"label": "Puedes irte cuando quieras." if es else "You could leave whenever you want.", "on_select": _stays_choice.bind(es)},
			{"label": "Esperas a alguien." if es else "You are waiting for someone.",               "on_select": _stays_waiting_for_someone.bind(es)},
		]},
	])

func _stays_punishment(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No." if es else "No."},
		{"speaker": "VAREK", "text": "El castigo lo imponen otros. Esto lo elegí yo." if es else "Punishment is imposed by others. This I chose."},
		{"speaker": "VAREK", "text": "Aunque ya no recuerdo bien cuándo." if es else "Though I no longer remember quite when."},
	] + _offer_deal_unknown_connection(es))

func _stays_choice(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Sí." if es else "Yes."},
		{"speaker": "VAREK", "text": "(silencio)" if es else "(silence)"},
		{"speaker": "VAREK", "text": "Pero hay algo que necesito resolver antes." if es else "But there is something I need to resolve first."},
	] + _offer_deal_unknown_connection(es))

func _stays_waiting_for_someone(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Sí." if es else "Yes."},
		{"speaker": "VAREK", "text": "Un viejo de Valdrek." if es else "An old man from Valdrek."},
		{"speaker": "VAREK", "text": "Tarde o temprano va a mandar a alguien. O va a venir él." if es else "Sooner or later he will send someone. Or he will come himself."},
		{"choices": [
			{"label": "¿Por qué ese viejo?" if es else "Why that old man?",                         "on_select": _why_wait_for_old_man.bind(es)},
			{"label": "No soy ese alguien." if es else "I am not that someone.",                    "on_select": _end_varek_conversation.bind(es)},
			{"label": "Quizás yo sea ese alguien." if es else "Maybe I am that someone.",           "on_select": _set_connection_and_show_known_offer.bind(es)},
		]},
	])

func _why_wait_for_old_man(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Porque le debo algo." if es else "Because I owe him something."},
		{"speaker": "VAREK", "text": "No oro. No sangre." if es else "Not gold. Not blood."},
		{"speaker": "VAREK", "text": "Una respuesta." if es else "An answer."},
		{"speaker": "VAREK", "text": "Se llama Jeicok." if es else "His name is Jeicok."},
	] + _offer_deal_unknown_connection(es))

func _introduce_jeicok_and_offer(es: bool) -> void:
	DialogueManager.show_sequence(_offer_deal_unknown_connection(es))

# ── Con quest: visita repetida (ya escuchó el approach antes) ────────────────

func _dlg_quest_return(es: bool) -> Array:
	var dlg_es: Array = [
		{"speaker": "VAREK", "text": "Sigues aquí."},
		{"speaker": "VAREK", "text": "La oferta sigue en pie.", "choices": [
			{"label": "Habla.",                  "on_select": _quest_offer.bind(es)},
			{"label": "No vine a escucharte.",   "on_select": _quest_refuse_before_offer.bind(es)},
		]},
	]
	var dlg_en: Array = [
		{"speaker": "VAREK", "text": "Still here."},
		{"speaker": "VAREK", "text": "The offer still stands.", "choices": [
			{"label": "Talk.",                    "on_select": _quest_offer.bind(es)},
			{"label": "I didn't come to listen.", "on_select": _quest_refuse_before_offer.bind(es)},
		]},
	]
	return dlg_es if es else dlg_en

# ── Con quest de Jeicok: el jugador llega con propósito ──────────────────────

func _dlg_quest_approach(es: bool) -> Array:
	var dlg_es: Array = [
		{"speaker": "VAREK", "text": "Así que llegas. Sabía que Jeicok mandaría a alguien. Tarde o temprano."},
		{"speaker": "VAREK", "text": "No voy a fingir que me sorprende."},
		{"speaker": "VAREK", "text": "Te propongo algo antes de que saquemos armas: escúchame. Después haces lo que quieras.", "choices": [
			{"label": "Habla.",                        "on_select": _quest_offer.bind(es)},
			{"label": "No vine a escucharte.",         "on_select": _quest_refuse_before_offer.bind(es)},
		]},
	]
	var dlg_en: Array = [
		{"speaker": "VAREK", "text": "So you came. I knew Jeicok would send someone. Sooner or later."},
		{"speaker": "VAREK", "text": "I'm not going to pretend I'm surprised."},
		{"speaker": "VAREK", "text": "Let me offer something before either of us draws steel: hear me out. After that, do what you want.", "choices": [
			{"label": "Talk.",                  "on_select": _quest_offer.bind(es)},
			{"label": "I didn't come to listen.", "on_select": _quest_refuse_before_offer.bind(es)},
		]},
	]
	return dlg_es if es else dlg_en

func _quest_offer(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Quinientas monedas si Jeicok deja de existir en Valdrek.", "gold": 500},
		{"speaker": "VAREK", "text": "O sigues siendo el perro de un viejo que no se ensucia las manos.", "choices": [
			{"label": "No.",         "on_select": _refuse_quest_offer_soft.bind(es)},
			{"label": "De acuerdo.", "on_select": _accept_deal.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Five hundred coins if Jeicok stops existing in Valdrek.", "gold": 500},
		{"speaker": "VAREK", "text": "Or you can keep being the dog of an old man who never gets his hands dirty.", "choices": [
			{"label": "No.",     "on_select": _refuse_quest_offer_soft.bind(es)},
			{"label": "Agreed.", "on_select": _accept_deal.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# ── Quest activa: rechazo de oferta ──────────────────────────────────────────

func _mark_quest_offer_refused_and_end(lines: Array) -> void:
	DialogueManager.set_flag("varek_quest_offer_refused", true)
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence(lines)

func _accept_quest_offer(es: bool) -> void:
	DialogueManager.set_flag("varek_quest_offer_refused", false)
	_accept_deal(es)

func _quest_offer_just_leave(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[{"speaker": "VAREK", "text": "Hazlo."}] if es else
		[{"speaker": "VAREK", "text": "Do it."}]
	)

func _quest_offer_stop_wasting(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[{"speaker": "VAREK", "text": "Entonces no me hagas perder más aire."}] if es else
		[{"speaker": "VAREK", "text": "Then stop wasting my air."}]
	)

# Pre-oferta: jugador se niega a escuchar antes de oír el trato
func _quest_refuse_before_offer(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Entonces no escuches."},
		{"speaker": "VAREK", "text": "El norte no persigue a quienes todavía pueden marcharse."},
		{"speaker": "VAREK", "text": "Vuelve cuando tus preguntas pesen más que tu orgullo."},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Then don't listen."},
		{"speaker": "VAREK", "text": "The north does not chase those who can still walk away."},
		{"speaker": "VAREK", "text": "Come back when your questions weigh more than your pride."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# Post-oferta: jugador escuchó las quinientas monedas y dijo No.
func _refuse_quest_offer_soft(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "No."},
		{"speaker": "VAREK", "text": "Qué palabra tan limpia para alguien que llegó hasta aquí con sangre en los pasos."},
		{"speaker": "VAREK", "text": "Entonces no me sirves.", "choices": [
			{"label": "Entonces me voy.",          "on_select": _rqos_leave.bind(es)},
			{"label": "No vine a servirte.",       "on_select": _quest_refuse_not_serving.bind(es)},
			{"label": "Aún quiero respuestas.",    "on_select": _quest_offer_refused_wants_answers.bind(es)},
			{"label": "¿Por qué no lo haces tú?", "on_select": _why_not_kill_jeicok_quest_active.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "No."},
		{"speaker": "VAREK", "text": "Such a clean word for someone who walked this far with blood on their steps."},
		{"speaker": "VAREK", "text": "Then you're no use to me.", "choices": [
			{"label": "Then I'm leaving.",              "on_select": _rqos_leave.bind(es)},
			{"label": "I didn't come to serve.",        "on_select": _quest_refuse_not_serving.bind(es)},
			{"label": "I still want answers.",          "on_select": _quest_offer_refused_wants_answers.bind(es)},
			{"label": "Why don't you do it yourself?", "on_select": _why_not_kill_jeicok_quest_active.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _rqos_leave(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Hazlo."},
			{"speaker": "VAREK", "text": "Vuelve con tu viejo y dile que el norte sigue respirando."},
		] if es else [
			{"speaker": "VAREK", "text": "Do it."},
			{"speaker": "VAREK", "text": "Go back to your old man and tell him the north is still breathing."},
		]
	)

# ── "No vine a servirte." ─────────────────────────────────────────────────────

func _quest_refuse_not_serving(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Todos sirven a algo."},
		{"speaker": "VAREK", "text": "A una casa. A una promesa. Al oro. Al miedo."},
		{"speaker": "VAREK", "text": "La diferencia es que algunos todavía necesitan mentirse sobre el nombre.", "choices": [
			{"label": "Me iré.",                 "on_select": _qrns_leave.bind(es)},
			{"label": "No me conoces.",          "on_select": _qrns_dont_know_me.bind(es)},
			{"label": "Intenta obligarme.",      "on_select": _escalate_to_combat.bind(es)},
			{"label": "No seré tu herramienta.", "on_select": _qrns_not_a_tool.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Everyone serves something."},
		{"speaker": "VAREK", "text": "A house. A promise. Gold. Fear."},
		{"speaker": "VAREK", "text": "The difference is that some still need to lie to themselves about the name.", "choices": [
			{"label": "I'll leave.",           "on_select": _qrns_leave.bind(es)},
			{"label": "You don't know me.",    "on_select": _qrns_dont_know_me.bind(es)},
			{"label": "Try to stop me.",       "on_select": _escalate_to_combat.bind(es)},
			{"label": "I won't be your tool.", "on_select": _qrns_not_a_tool.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _qrns_leave(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Buena elección."},
			{"speaker": "VAREK", "text": "Casi pareció sabiduría."},
		] if es else [
			{"speaker": "VAREK", "text": "Good choice."},
			{"speaker": "VAREK", "text": "Almost looked like wisdom."},
		]
	)

func _qrns_not_a_tool(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Entonces no sirves."},
			{"speaker": "VAREK", "text": "Vuelve con Jeicok y dile que todavía sabe elegir manos blandas."},
		] if es else [
			{"speaker": "VAREK", "text": "Then you're useless."},
			{"speaker": "VAREK", "text": "Go back to Jeicok and tell him he still knows how to pick soft hands."},
		]
	)

func _qrns_dont_know_me(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "No necesito conocerte."},
		{"speaker": "VAREK", "text": "Solo necesito saber cuánto tardas en romperte.", "choices": [
			{"label": "Veremos.",                "on_select": _escalate_to_combat.bind(es)},
			{"label": "Me voy.",                 "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "Acepto el trato.",        "on_select": _accept_quest_offer.bind(es)},
			{"label": "No seré tu herramienta.", "on_select": _qrns_not_a_tool.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "I don't need to know you."},
		{"speaker": "VAREK", "text": "I just need to know how long it takes you to break.", "choices": [
			{"label": "We'll see.",            "on_select": _escalate_to_combat.bind(es)},
			{"label": "I'm leaving.",          "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "I accept the deal.",    "on_select": _accept_quest_offer.bind(es)},
			{"label": "I won't be your tool.", "on_select": _qrns_not_a_tool.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# ── "Aún quiero respuestas." ──────────────────────────────────────────────────

func _quest_offer_refused_wants_answers(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Las respuestas no se regalan."},
		{"speaker": "VAREK", "text": "Jeicok te envió por una verdad cómoda."},
		{"speaker": "VAREK", "text": "Yo te ofrecí una útil.", "choices": [
			{"label": "¿Qué verdad oculta Jeicok?",               "on_select": _qorwa_hidden_truth.bind(es)},
			{"label": "¿Qué pasó en el Bastión?",                  "on_select": _quest_offer_bastion_truth.bind(es)},
			{"label": "No mataré por respuestas.",                 "on_select": _qorwa_wont_kill.bind(es)},
			{"label": "Entonces no tenemos nada más que hablar.",  "on_select": _qorwa_done_talking.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Answers aren't free."},
		{"speaker": "VAREK", "text": "Jeicok sent you for a comfortable truth."},
		{"speaker": "VAREK", "text": "I offered you a useful one.", "choices": [
			{"label": "What truth is Jeicok hiding?",      "on_select": _qorwa_hidden_truth.bind(es)},
			{"label": "What happened at the Bastion?",     "on_select": _quest_offer_bastion_truth.bind(es)},
			{"label": "I won't kill for answers.",         "on_select": _qorwa_wont_kill.bind(es)},
			{"label": "Then we have nothing left to say.", "on_select": _qorwa_done_talking.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _qorwa_wont_kill(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Entonces conservarás las manos limpias."},
			{"speaker": "VAREK", "text": "Y la ignorancia intacta."},
		] if es else [
			{"speaker": "VAREK", "text": "Then you'll keep your hands clean."},
			{"speaker": "VAREK", "text": "And your ignorance intact."},
		]
	)

func _qorwa_done_talking(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[{"speaker": "VAREK", "text": "Por fin estamos de acuerdo."}] if es else
		[{"speaker": "VAREK", "text": "Finally, we agree on something."}]
	)

func _qorwa_hidden_truth(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Pregúntale por el Bastión."},
		{"speaker": "VAREK", "text": "Pregúntale por los que quedaron del otro lado."},
		{"speaker": "VAREK", "text": "Luego mira cuánto tarda en elegir sus palabras.", "choices": [
			{"label": "¿Qué pasó en el Bastión?", "on_select": _quest_offer_bastion_truth.bind(es)},
			{"label": "Acepto el trato.",          "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                       "on_select": _qorwa_hidden_no.bind(es)},
			{"label": "Me voy.",                   "on_select": _qorwa_hidden_leave.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Ask him about the Bastion."},
		{"speaker": "VAREK", "text": "Ask him about those who stayed on the other side."},
		{"speaker": "VAREK", "text": "Then watch how long it takes him to choose his words.", "choices": [
			{"label": "What happened at the Bastion?", "on_select": _quest_offer_bastion_truth.bind(es)},
			{"label": "I accept the deal.",            "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                           "on_select": _qorwa_hidden_no.bind(es)},
			{"label": "I'm leaving.",                  "on_select": _qorwa_hidden_leave.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _qorwa_hidden_no(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Entonces vuelve con tu viejo."},
			{"speaker": "VAREK", "text": "Pregúntale cuántas puertas puede cerrar un hombre antes de empezar a llamarlas destino."},
		] if es else [
			{"speaker": "VAREK", "text": "Then go back to your old man."},
			{"speaker": "VAREK", "text": "Ask him how many doors a man can close before he starts calling them destiny."},
		]
	)

func _qorwa_hidden_leave(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Hazlo."},
			{"speaker": "VAREK", "text": "Pero camina sabiendo que ahora llevas una pregunta más."},
		] if es else [
			{"speaker": "VAREK", "text": "Do it."},
			{"speaker": "VAREK", "text": "But walk knowing you now carry one more question."},
		]
	)

# ── "¿Qué pasó en el Bastión?" ────────────────────────────────────────────────

func _quest_offer_bastion_truth(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Cayó."},
		{"speaker": "VAREK", "text": "Y Jeicok aprendió a llamar elección a una puerta cerrada.", "choices": [
			{"label": "Acepto.",                "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                    "on_select": _qobt_no.bind(es)},
			{"label": "Me voy.",                "on_select": _qobt_leave.bind(es)},
			{"label": "Ya escuché suficiente.", "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "It fell."},
		{"speaker": "VAREK", "text": "And Jeicok learned to call a closed door a choice.", "choices": [
			{"label": "I accept.",          "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                "on_select": _qobt_no.bind(es)},
			{"label": "I'm leaving.",       "on_select": _qobt_leave.bind(es)},
			{"label": "I've heard enough.", "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _qobt_no(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Entonces vuelve con tu viejo."},
			{"speaker": "VAREK", "text": "Pregúntale cuántas puertas puede cerrar un hombre antes de empezar a llamarlas destino."},
		] if es else [
			{"speaker": "VAREK", "text": "Then go back to your old man."},
			{"speaker": "VAREK", "text": "Ask him how many doors a man can close before he starts calling them destiny."},
		]
	)

func _qobt_leave(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Hazlo."},
			{"speaker": "VAREK", "text": "Pero si vuelves, no finjas que sigues vacío de preguntas."},
		] if es else [
			{"speaker": "VAREK", "text": "Do it."},
			{"speaker": "VAREK", "text": "But if you come back, don't pretend you're still empty of questions."},
		]
	)

# ── "¿Por qué no lo haces tú?" — quest activa ────────────────────────────────

func _why_not_kill_jeicok_quest_active(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Porque Jeicok me conoce."},
		{"speaker": "VAREK", "text": "Si me ve venir, sabrá qué parte de la noche volvió por él."},
		{"speaker": "VAREK", "text": "Y porque no camino hasta Valdrek para ensuciarme las manos con alguien que ya vive medio enterrado."},
		{"speaker": "VAREK", "text": "Para eso sirven los que llegan con hambre, dudas y una espada que todavía cree ser justicia.", "choices": [
			{"label": "Hablas como si conocieras mi poder.",    "on_select": _wnkja_power_challenge.bind(es)},
			{"label": "Entonces solo buscas una mano barata.", "on_select": _wnkja_cheap_hand.bind(es)},
			{"label": "Me estás usando.",                      "on_select": _wnkja_using_me.bind(es)},
			{"label": "Entonces terminemos el trato.",         "on_select": _accept_quest_offer.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Because Jeicok knows me."},
		{"speaker": "VAREK", "text": "If he sees me coming, he'll know what part of the night came back for him."},
		{"speaker": "VAREK", "text": "And because I don't walk to Valdrek to dirty my hands with someone who already lives half-buried."},
		{"speaker": "VAREK", "text": "That's what those who arrive hungry, full of doubts, and with a sword that still thinks it's justice are for.", "choices": [
			{"label": "You speak as if you know my power.",  "on_select": _wnkja_power_challenge.bind(es)},
			{"label": "So you just need a cheap hand.",      "on_select": _wnkja_cheap_hand.bind(es)},
			{"label": "You're using me.",                    "on_select": _wnkja_using_me.bind(es)},
			{"label": "Then let's finish the deal.",         "on_select": _accept_quest_offer.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _wnkja_power_challenge(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Ríe bajo."},
		{"speaker": "VAREK", "text": "Tu poder."},
		{"speaker": "VAREK", "text": "Podrías ser una sombra del Quince escondida bajo otra piel."},
		{"speaker": "VAREK", "text": "O solo otra criatura con demasiada voz y poca tumba."},
		{"speaker": "VAREK", "text": "He visto cosas más grandes que tu orgullo terminar de rodillas.", "choices": [
			{"label": "Veremos.",             "on_select": _escalate_to_combat.bind(es)},
			{"label": "Mejor me voy.",        "on_select": _wnkja_pc_leave.bind(es)},
			{"label": "Terminemos el trato.", "on_select": _accept_quest_offer.bind(es)},
			{"label": "Cuida tu lengua.",     "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "He laughs under his breath."},
		{"speaker": "VAREK", "text": "Your power."},
		{"speaker": "VAREK", "text": "You could be a shadow of the Fifteen hiding under a different skin."},
		{"speaker": "VAREK", "text": "Or just another creature with too much voice and not enough grave."},
		{"speaker": "VAREK", "text": "I've seen things bigger than your pride end up on their knees.", "choices": [
			{"label": "We'll see.",             "on_select": _escalate_to_combat.bind(es)},
			{"label": "I'd better leave.",      "on_select": _wnkja_pc_leave.bind(es)},
			{"label": "Let's finish the deal.", "on_select": _accept_quest_offer.bind(es)},
			{"label": "Watch your tongue.",     "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _wnkja_pc_leave(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Al fin."},
			{"speaker": "VAREK", "text": "La prudencia se parece mucho al miedo cuando se mira desde lejos."},
		] if es else [
			{"speaker": "VAREK", "text": "Finally."},
			{"speaker": "VAREK", "text": "Prudence looks a lot like fear when you're watching from a distance."},
		]
	)

func _wnkja_cheap_hand(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Busco una mano que no me importe perder."},
		{"speaker": "VAREK", "text": "Si eso te ofende, todavía puedes marcharte.", "choices": [
			{"label": "Acepto el trato.", "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",              "on_select": _quest_offer_stop_wasting.bind(es)},
			{"label": "Me voy.",          "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "Oblígame.",        "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "I'm looking for a hand I don't mind losing."},
		{"speaker": "VAREK", "text": "If that offends you, you can still walk away.", "choices": [
			{"label": "I accept the deal.", "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                "on_select": _quest_offer_stop_wasting.bind(es)},
			{"label": "I'm leaving.",       "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "Make me.",           "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _wnkja_using_me(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Claro."},
		{"speaker": "VAREK", "text": "La diferencia es que yo no te lo oculto.", "choices": [
			{"label": "Eso no lo hace mejor.",  "on_select": _wnkja_not_better.bind(es)},
			{"label": "Al menos eres honesto.", "on_select": _wnkja_honest.bind(es)},
			{"label": "Acepto.",                "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                    "on_select": _quest_offer_stop_wasting.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Of course."},
		{"speaker": "VAREK", "text": "The difference is I'm not hiding it from you.", "choices": [
			{"label": "That doesn't make it better.", "on_select": _wnkja_not_better.bind(es)},
			{"label": "At least you're honest.",      "on_select": _wnkja_honest.bind(es)},
			{"label": "I accept.",                    "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                          "on_select": _quest_offer_stop_wasting.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _wnkja_not_better(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "No."},
		{"speaker": "VAREK", "text": "Solo lo hace claro.", "choices": [
			{"label": "Acepto.",                 "on_select": _accept_quest_offer.bind(es)},
			{"label": "Me voy.",                 "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "No seré tu herramienta.", "on_select": _wnkja_nb_not_tool.bind(es)},
			{"label": "Ya escuché suficiente.",  "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "No."},
		{"speaker": "VAREK", "text": "It just makes it clear.", "choices": [
			{"label": "I accept.",             "on_select": _accept_quest_offer.bind(es)},
			{"label": "I'm leaving.",          "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "I won't be your tool.", "on_select": _wnkja_nb_not_tool.bind(es)},
			{"label": "I've heard enough.",    "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _wnkja_nb_not_tool(es: bool) -> void:
	_mark_quest_offer_refused_and_end(
		[
			{"speaker": "VAREK", "text": "Entonces no sirves."},
			{"speaker": "VAREK", "text": "Vuelve con Jeicok y dile que todavía sabe elegir manos blandas."},
		] if es else [
			{"speaker": "VAREK", "text": "Then you're useless."},
			{"speaker": "VAREK", "text": "Go back to Jeicok and tell him he still knows how to pick soft hands."},
		]
	)

func _wnkja_honest(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "No confundas honestidad con virtud."},
		{"speaker": "VAREK", "text": "Solo soy demasiado viejo para decorar mis miserias.", "choices": [
			{"label": "Acepto.",                         "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                             "on_select": _quest_offer_stop_wasting.bind(es)},
			{"label": "Me voy.",                         "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "¿Y Jeicok sí decora las suyas?", "on_select": _wnkja_jeicok_decorates.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Don't confuse honesty with virtue."},
		{"speaker": "VAREK", "text": "I'm just too old to decorate my miseries.", "choices": [
			{"label": "I accept.",                 "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                       "on_select": _quest_offer_stop_wasting.bind(es)},
			{"label": "I'm leaving.",              "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "Does Jeicok decorate his?", "on_select": _wnkja_jeicok_decorates.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _wnkja_jeicok_decorates(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Jeicok decora sus heridas con paciencia."},
		{"speaker": "VAREK", "text": "Y la gente confunde eso con bondad.", "choices": [
			{"label": "Acepto.",                "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                    "on_select": _quest_offer_stop_wasting.bind(es)},
			{"label": "Me voy.",                "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "Ya escuché suficiente.", "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Jeicok decorates his wounds with patience."},
		{"speaker": "VAREK", "text": "And people mistake that for kindness.", "choices": [
			{"label": "I accept.",          "on_select": _accept_quest_offer.bind(es)},
			{"label": "No.",                "on_select": _quest_offer_stop_wasting.bind(es)},
			{"label": "I'm leaving.",       "on_select": _quest_offer_just_leave.bind(es)},
			{"label": "I've heard enough.", "on_select": _escalate_to_combat.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

# ── Return visit — varek_quest_offer_refused == true ─────────────────────────

func _dlg_quest_offer_refused_resume(es: bool) -> Array:
	var dlg_es: Array = [
		{"speaker": "VAREK", "text": "Volviste."},
		{"speaker": "VAREK", "text": "Dime que no cruzaste el norte otra vez solo para seguir dudando.", "choices": [
			{"label": "Acepto el trato.",          "on_select": _qorr_accept.bind(es)},
			{"label": "No.",                       "on_select": _quest_offer_resume_no.bind(es)},
			{"label": "¿Por qué no lo haces tú?", "on_select": _why_not_kill_jeicok_quest_active.bind(es)},
			{"label": "Aún quiero respuestas.",    "on_select": _quest_offer_refused_wants_answers.bind(es)},
		]},
	]
	var dlg_en: Array = [
		{"speaker": "VAREK", "text": "You came back."},
		{"speaker": "VAREK", "text": "Tell me you didn't cross the north again just to keep doubting.", "choices": [
			{"label": "I accept the deal.",             "on_select": _qorr_accept.bind(es)},
			{"label": "No.",                            "on_select": _quest_offer_resume_no.bind(es)},
			{"label": "Why don't you do it yourself?", "on_select": _why_not_kill_jeicok_quest_active.bind(es)},
			{"label": "I still want answers.",         "on_select": _quest_offer_refused_wants_answers.bind(es)},
		]},
	]
	return dlg_es if es else dlg_en

func _qorr_accept(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Sabía que volverías."},
		{"speaker": "VAREK", "text": "Todos tardan distinto en reconocer su precio."},
		{"speaker": "VAREK", "text": "Jeicok está en Valdrek. Cerca del fuego."},
		{"speaker": "VAREK", "text": "Haz que deje de respirar. Luego vuelve."},
		{"speaker": "VAREK", "text": "Quizá descubras que mi oro no es lo único que puedo darte."},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "I knew you'd come back."},
		{"speaker": "VAREK", "text": "Everyone takes their own time to recognize their price."},
		{"speaker": "VAREK", "text": "Jeicok is in Valdrek. Near the fire."},
		{"speaker": "VAREK", "text": "Make him stop breathing. Then come back."},
		{"speaker": "VAREK", "text": "Perhaps you'll find that my gold isn't the only thing I can offer you."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(func(): _accept_quest_offer(es), CONNECT_ONE_SHOT)

func _quest_offer_resume_no(es: bool) -> void:
	var variants_es: Array = [
		[
			{"speaker": "VAREK", "text": "Bah."},
			{"speaker": "VAREK", "text": "Pierdo el tiempo contigo."},
		],
		[
			{"speaker": "VAREK", "text": "Entonces vete."},
			{"speaker": "VAREK", "text": "El norte no necesita otra conciencia temblando."},
		],
		[
			{"speaker": "VAREK", "text": "Sigues respirando dudas."},
			{"speaker": "VAREK", "text": "Qué desperdicio."},
		],
		[
			{"speaker": "VAREK", "text": "Vuelve cuando la moral pese menos que el hambre."},
		],
	]
	var variants_en: Array = [
		[
			{"speaker": "VAREK", "text": "Bah."},
			{"speaker": "VAREK", "text": "I'm wasting my time with you."},
		],
		[
			{"speaker": "VAREK", "text": "Then leave."},
			{"speaker": "VAREK", "text": "The north doesn't need another trembling conscience."},
		],
		[
			{"speaker": "VAREK", "text": "You're still breathing doubts."},
			{"speaker": "VAREK", "text": "What a waste."},
		],
		[
			{"speaker": "VAREK", "text": "Come back when morality weighs less than hunger."},
		],
	]
	DialogueManager.set_flag("varek_offer_available", true)
	var idx: int = randi() % 4
	DialogueManager.show_sequence(variants_es[idx] if es else variants_en[idx])

# ── Rechazar ──────────────────────────────────────────────────────────────────

func _refuse_deal(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Qué lástima. Pensé que eras más pragmático."},
		{"speaker": "VAREK", "text": "Entonces que sea a las malas."},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "What a shame. I thought you were more pragmatic."},
		{"speaker": "VAREK", "text": "Then the hard way it is."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_start_combat, CONNECT_ONE_SHOT)

# ── Rechazar suave — sin combate inmediato ────────────────────────────────────

func _refuse_deal_soft(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Entonces viniste a mirar ruinas y hacer preguntas inútiles." if es else "Then you came to look at ruins and ask pointless questions."},
		{"speaker": "VAREK", "text": "Qué noble.\nQué poco útil." if es else "How noble.\nHow useless.", "choices": [
			{"label": "Entonces me voy." if es else "Then I am leaving.",                    "on_select": _refuse_soft_leave.bind(es)},
			{"label": "No recibo órdenes tuyas." if es else "I do not take orders from you.", "on_select": _refuse_soft_challenge.bind(es)},
			{"label": "Aún quiero respuestas." if es else "I still want answers.",            "on_select": _refuse_soft_answers.bind(es)},
			{"label": "¿Por qué no lo haces tú?" if es else "Why not do it yourself?",       "on_select": _why_not_kill_jeicok_yourself.bind(es)},
		]},
	])

func _refuse_soft_leave(es: bool) -> void:
	DialogueManager.set_flag("varek_deal_refused", true)
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Hazlo." if es else "Do it."},
		{"speaker": "VAREK", "text": "El norte ya tiene suficientes fantasmas." if es else "The north already has enough ghosts."},
	])

func _refuse_soft_challenge(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No." if es else "No."},
		{"speaker": "VAREK", "text": "Pero estás en mi tierra, frente a mis muertos, respirando mi paciencia." if es else "But you are on my land, in front of my dead, breathing my patience.", "choices": [
			{"label": "Me iré." if es else "I will go.",                           "on_select": _refuse_soft_challenge_leave.bind(es)},
			{"label": "Intenta echarme." if es else "Try to throw me out.",        "on_select": _escalate_to_combat.bind(es)},
			{"label": "No busco pelea." if es else "I am not looking for a fight.", "on_select": _refuse_soft_challenge_stand.bind(es)},
			{"label": "Ya escuché suficiente." if es else "I have heard enough.",   "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _refuse_soft_challenge_leave(es: bool) -> void:
	DialogueManager.set_flag("varek_deal_refused", true)
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Buena decisión." if es else "Good decision."},
		{"speaker": "VAREK", "text": "Casi pareció sabiduría." if es else "Almost looked like wisdom."},
	])

func _refuse_soft_challenge_stand(es: bool) -> void:
	DialogueManager.set_flag("varek_deal_refused", true)
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Entonces deja de caminar como si la estuvieras buscando." if es else "Then stop walking like you are looking for one."},
		{"speaker": "VAREK", "text": "Vete." if es else "Go."},
	])

func _refuse_soft_answers(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Las respuestas no se entregan gratis." if es else "Answers are not free."},
		{"speaker": "VAREK", "text": "Pero tú ya rechazaste pagar el precio." if es else "But you already refused to pay the cost.", "choices": [
			{"label": "No mataré por respuestas." if es else "I will not kill for answers.",                "on_select": _refuse_answers_clean_hands.bind(es)},
			{"label": "Tal vez haya otro precio." if es else "Maybe there is another price.",               "on_select": _refuse_answers_other_price.bind(es)},
			{"label": "Entonces no hay nada más que hablar." if es else "Then there is nothing more to say.", "on_select": _refuse_answers_nothing_more.bind(es)},
			{"label": "Te equivocas conmigo." if es else "You have me wrong.",                              "on_select": _refuse_answers_wrong.bind(es)},
		]},
	])

func _refuse_answers_clean_hands(es: bool) -> void:
	DialogueManager.set_flag("varek_deal_refused", true)
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Entonces conservarás las manos limpias." if es else "Then you will keep your hands clean."},
		{"speaker": "VAREK", "text": "Y la ignorancia intacta." if es else "And your ignorance intact."},
	])

func _refuse_answers_other_price(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No para esto." if es else "Not for this."},
		{"speaker": "VAREK", "text": "Jeicok respira. Esa es la deuda." if es else "Jeicok breathes. That is the debt.", "choices": [
			{"label": "Acepto." if es else "I accept.",                                "on_select": _accept_deal.bind(es)},
			{"label": "Entonces me voy." if es else "Then I am leaving.",              "on_select": _refuse_soft_leave.bind(es)},
			{"label": "¿Por qué no lo haces tú?" if es else "Why not do it yourself?", "on_select": _why_not_kill_jeicok_yourself.bind(es)},
		]},
	])

func _refuse_answers_nothing_more(es: bool) -> void:
	DialogueManager.set_flag("varek_deal_refused", true)
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Por fin estamos de acuerdo." if es else "Finally we agree."},
	])

func _refuse_answers_wrong(es: bool) -> void:
	DialogueManager.set_flag("varek_deal_refused", true)
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Eso espero." if es else "I hope so."},
		{"speaker": "VAREK", "text": "La gente predecible aburre antes de morir." if es else "Predictable people bore you before they die."},
	])

# ── ¿Por qué no lo haces tú? — versión completa ──────────────────────────────

func _why_not_kill_jeicok_yourself(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Porque Jeicok me conoce." if es else "Because Jeicok knows me."},
		{"speaker": "VAREK", "text": "Si me ve venir, sabrá qué parte de la noche volvió por él." if es else "If he sees me coming, he will know what part of the night came back for him."},
		{"speaker": "VAREK", "text": "Y porque no camino hasta Valdrek para ensuciarme las manos con un viejo que ya vive medio enterrado." if es else "And I do not walk to Valdrek to dirty my hands with an old man who already lives half-buried."},
		{"speaker": "VAREK", "text": "Para eso sirven los desesperados con hambre de oro." if es else "That is what desperate people hungry for gold are for.", "choices": [
			{"label": "Hablas como si conocieras mi poder." if es else "You speak as if you knew my strength.",          "on_select": _why_not_my_power.bind(es)},
			{"label": "Entonces solo buscas un cuchillo barato." if es else "Then you are just looking for a cheap blade.", "on_select": _why_not_cheap_blade.bind(es)},
			{"label": "Me estás usando." if es else "You are using me.",                                                 "on_select": _why_not_using_me.bind(es)},
			{"label": "Entonces terminaré el trato." if es else "Then I will finish the deal.",                         "on_select": _why_not_accept.bind(es)},
		]},
	])

func _why_not_my_power(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "(ríe)" if es else "(laughs)"},
		{"speaker": "VAREK", "text": "Podrías ser un guerrero del Quince escondido bajo otra piel." if es else "You could be a XV warrior hiding under another skin."},
		{"speaker": "VAREK", "text": "O podrías ser solo otra criatura con demasiada voz y poca tumba." if es else "Or just another creature with too much voice and too little grave."},
		{"speaker": "VAREK", "text": "He devorado cosas más grandes que tu orgullo." if es else "I have devoured things larger than your pride.", "choices": [
			{"label": "Veremos." if es else "We will see.",                                                               "on_select": _escalate_to_combat.bind(es)},
			{"label": "Mejor me voy." if es else "I had better go.",                                                     "on_select": _why_not_my_power_go.bind(es)},
			{"label": "Terminemos el trato de una vez." if es else "Let us finish the deal.",                           "on_select": _why_not_accept.bind(es)},
			{"label": "Sigue hablando y perderás algo más que paciencia." if es else "Keep talking and you will lose more than patience.", "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _why_not_my_power_go(es: bool) -> void:
	DialogueManager.set_flag("varek_deal_refused", true)
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Al fin." if es else "Finally."},
		{"speaker": "VAREK", "text": "La prudencia se parece mucho al miedo cuando se mira de lejos." if es else "Prudence looks a lot like fear from a distance."},
	])

func _why_not_accept(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Bien." if es else "Good."},
		{"speaker": "VAREK", "text": "Sabes cuándo frenar." if es else "You know when to stop."},
	])
	DialogueManager.dialogue_ended.connect(func(): _accept_deal(es), CONNECT_ONE_SHOT)

func _why_not_cheap_blade(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Busco una mano que no me importe perder." if es else "I am looking for a hand I do not mind losing."},
		{"speaker": "VAREK", "text": "Si eso te ofende, todavía puedes marcharte." if es else "If that offends you, you can still leave.", "choices": [
			{"label": "Acepto el trato." if es else "I accept the deal.", "on_select": _accept_deal.bind(es)},
			{"label": "No." if es else "No.",                             "on_select": _why_not_cheap_no.bind(es)},
			{"label": "Me voy." if es else "I am leaving.",              "on_select": _refuse_soft_leave.bind(es)},
			{"label": "Oblígame." if es else "Make me.",                 "on_select": _escalate_to_combat.bind(es)},
		]},
	])

func _why_not_cheap_no(es: bool) -> void:
	DialogueManager.set_flag("varek_deal_refused", true)
	DialogueManager.set_flag("varek_offer_available", true)
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Entonces dejas de servirme." if es else "Then you are of no use to me."},
		{"speaker": "VAREK", "text": "Vete." if es else "Go."},
	])

func _why_not_using_me(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "Claro." if es else "Of course."},
		{"speaker": "VAREK", "text": "La diferencia es que yo no te lo oculto." if es else "The difference is I do not hide it from you.", "choices": [
			{"label": "Eso no lo hace mejor." if es else "That does not make it better.", "on_select": _why_not_using_not_better.bind(es)},
			{"label": "Al menos eres honesto." if es else "At least you are honest.",     "on_select": _why_not_using_honest.bind(es)},
			{"label": "Acepto." if es else "I accept.",                                   "on_select": _accept_deal.bind(es)},
			{"label": "No." if es else "No.",                                             "on_select": _why_not_cheap_no.bind(es)},
		]},
	])

func _why_not_using_not_better(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No." if es else "No."},
		{"speaker": "VAREK", "text": "Solo lo hace claro." if es else "It just makes it clear.", "choices": [
			{"label": "Acepto." if es else "I accept.",    "on_select": _accept_deal.bind(es)},
			{"label": "Me voy." if es else "I am leaving.", "on_select": _refuse_soft_leave.bind(es)},
		]},
	])

func _why_not_using_honest(es: bool) -> void:
	DialogueManager.show_sequence([
		{"speaker": "VAREK", "text": "No confundas honestidad con virtud." if es else "Do not confuse honesty with virtue."},
		{"speaker": "VAREK", "text": "Solo soy demasiado viejo para decorar mis miserias." if es else "I am just too old to decorate my miseries.", "choices": [
			{"label": "Acepto." if es else "I accept.",    "on_select": _accept_deal.bind(es)},
			{"label": "Me voy." if es else "I am leaving.", "on_select": _refuse_soft_leave.bind(es)},
		]},
	])

# ── Aceptar ───────────────────────────────────────────────────────────────────

func _accept_deal(es: bool) -> void:
	DialogueManager.set_flag("varek_deal_taken", true)
	DialogueManager.set_flag("varek_gold",        500)
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Sabía que eras pragmático. El oro ya es tuyo.", "gold": 500},
		{"speaker": "VAREK", "text": "Jeicok espera.", "choices": [
			{"label": "Entendido. Me voy.",               "on_select": _leave_passive.bind(es)},
			{"label": "No vas a ver ese trato cumplido.", "on_select": _fight_after_accept.bind(es)},
		]},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "I knew you were pragmatic. The gold is yours.", "gold": 500},
		{"speaker": "VAREK", "text": "Jeicok is waiting.", "choices": [
			{"label": "Understood. I'll go.",              "on_select": _leave_passive.bind(es)},
			{"label": "You won't see that deal through.", "on_select": _fight_after_accept.bind(es)},
		]},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)

func _leave_passive(_es: bool) -> void:
	_state = State.PASSIVE
	_prompt.visible = false
	remove_from_group("npc")
	add_to_group("enemy")

func _fight_after_accept(es: bool) -> void:
	var lines_es: Array = [{"speaker": "VAREK", "text": "...Qué desperdicio."}]
	var lines_en: Array = [{"speaker": "VAREK", "text": "...What a waste."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_start_combat, CONNECT_ONE_SHOT)

# ── Recompensa traición: el jugador mató a Jeicok (PATH B) ───────────────────

func _on_interact_reward() -> void:
	var es: bool = I18nManager.get_language() == "es"
	var steps_es: Array = [
		{"speaker": "VAREK", "text": "Así que lo hiciste.", "choices": [
			{"label": "El trato era claro.",   "on_select": _reward_deal_clear.bind(es)},
			{"label": "No pareces feliz.",     "on_select": _reward_not_happy.bind(es)},
			{"label": "Ya está hecho.",        "on_select": _reward_done.bind(es)},
			{"label": "Págame.",               "on_select": _reward_pay_me.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "VAREK", "text": "So you did it.", "choices": [
			{"label": "The deal was clear.",   "on_select": _reward_deal_clear.bind(es)},
			{"label": "You don't look happy.", "on_select": _reward_not_happy.bind(es)},
			{"label": "It's done.",            "on_select": _reward_done.bind(es)},
			{"label": "Pay me.",               "on_select": _reward_pay_me.bind(es)},
		]},
	]
	DialogueManager.show_sequence(steps_es if es else steps_en)

func _reward_deal_clear(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Sí."},
		{"speaker": "VAREK", "text": "(pausa)"},
		{"speaker": "VAREK", "text": "Eso es lo que lo vuelve peor."},
		{"speaker": "VAREK", "text": "Toma. La armadura es tuya. No preguntes de quién fue. Ya no importa."},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Yes."},
		{"speaker": "VAREK", "text": "(pause)"},
		{"speaker": "VAREK", "text": "That's what makes it worse."},
		{"speaker": "VAREK", "text": "Here. The armor is yours. Don't ask who it belonged to. It doesn't matter anymore."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_give_tainted_armor, CONNECT_ONE_SHOT)

func _reward_not_happy(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Porque algunas victorias llegan demasiado tarde."},
		{"speaker": "VAREK", "text": "(pausa)"},
		{"speaker": "VAREK", "text": "Quédatela."},
		{"speaker": "VAREK", "text": "Le pertenecía al Quince… igual que nosotros."},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Because some victories come too late."},
		{"speaker": "VAREK", "text": "(pause)"},
		{"speaker": "VAREK", "text": "Keep it."},
		{"speaker": "VAREK", "text": "It belonged to the XV… just like we did."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_give_tainted_armor, CONNECT_ONE_SHOT)

func _reward_done(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "No."},
		{"speaker": "VAREK", "text": "(pausa)"},
		{"speaker": "VAREK", "text": "Hechos están los muertos."},
		{"speaker": "VAREK", "text": "Lo nuestro apenas empieza a pudrirse."},
		{"speaker": "VAREK", "text": "(te pasa la armadura sin mirarte)"},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "No."},
		{"speaker": "VAREK", "text": "(pause)"},
		{"speaker": "VAREK", "text": "The dead are done."},
		{"speaker": "VAREK", "text": "What we have is just starting to rot."},
		{"speaker": "VAREK", "text": "(passes the armor without looking at you)"},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_give_tainted_armor, CONNECT_ONE_SHOT)

func _reward_pay_me(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Ahí está."},
		{"speaker": "VAREK", "text": "(pausa)"},
		{"speaker": "VAREK", "text": "Al final todos aprendemos a hablar claro."},
		{"speaker": "VAREK", "text": "Toma. La armadura. Y quédate lejos de la Casa del Quince."},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "There it is."},
		{"speaker": "VAREK", "text": "(pause)"},
		{"speaker": "VAREK", "text": "In the end, we all learn to speak plainly."},
		{"speaker": "VAREK", "text": "Here. The armor. And stay away from the House of the XV."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_give_tainted_armor, CONNECT_ONE_SHOT)

func _give_tainted_armor() -> void:
	DialogueManager.set_flag("varek_alliance", true)
	InventorySystem.add_or_drop("quince_armor_tainted", global_position)
	_state = State.PASSIVE
	_prompt.visible = false
	GameManager.trigger_quest_ending("B")

# ── PATH E: antes del combate — cobró y ahora ataca a Varek ──────────────────

func _on_interact_path_e() -> void:
	var es: bool = I18nManager.get_language() == "es"
	var steps_es: Array = [
		{"speaker": "VAREK", "text": "Nunca pensé que alguien realmente lo haría.", "choices": [
			{"label": "El trato terminó.",      "on_select": _path_e_deal_over.bind(es)},
			{"label": "No confío en nadie.",    "on_select": _path_e_distrust.bind(es)},
			{"label": "Ahora te toca.",         "on_select": _path_e_your_turn.bind(es)},
			{"label": "...",                    "on_select": _path_e_silence.bind(es)},
		]},
	]
	var steps_en: Array = [
		{"speaker": "VAREK", "text": "I never thought anyone would actually do it.", "choices": [
			{"label": "The deal is done.",      "on_select": _path_e_deal_over.bind(es)},
			{"label": "I don't trust anyone.", "on_select": _path_e_distrust.bind(es)},
			{"label": "Now it's your turn.",   "on_select": _path_e_your_turn.bind(es)},
			{"label": "...",                   "on_select": _path_e_silence.bind(es)},
		]},
	]
	DialogueManager.show_sequence(steps_es if es else steps_en)

func _path_e_deal_over(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "No."},
		{"speaker": "VAREK", "text": "El trato termina cuando ambos dejan de respirar."},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "No."},
		{"speaker": "VAREK", "text": "The deal ends when both sides stop breathing."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_start_combat, CONNECT_ONE_SHOT)

func _path_e_distrust(es: bool) -> void:
	var lines_es: Array = [{"speaker": "VAREK", "text": "Entonces ya estás más solo que yo."}]
	var lines_en: Array = [{"speaker": "VAREK", "text": "Then you're already more alone than I am."}]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_start_combat, CONNECT_ONE_SHOT)

func _path_e_your_turn(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Claro."},
		{"speaker": "VAREK", "text": "(sonrisa apenas)"},
		{"speaker": "VAREK", "text": "Debí imaginarlo."},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Of course."},
		{"speaker": "VAREK", "text": "(a faint smile)"},
		{"speaker": "VAREK", "text": "Should have seen it coming."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_start_combat, CONNECT_ONE_SHOT)

func _path_e_silence(es: bool) -> void:
	var lines_es: Array = [
		{"speaker": "VAREK", "text": "Sí."},
		{"speaker": "VAREK", "text": "Yo también habría guardado silencio."},
	]
	var lines_en: Array = [
		{"speaker": "VAREK", "text": "Yes."},
		{"speaker": "VAREK", "text": "I would have stayed quiet too."},
	]
	DialogueManager.show_sequence(lines_es if es else lines_en)
	DialogueManager.dialogue_ended.connect(_start_combat, CONNECT_ONE_SHOT)

# ── Combate ───────────────────────────────────────────────────────────────────

func _start_combat() -> void:
	_state = State.COMBAT
	_prompt.visible      = false
	_hp_bar_bg.visible   = true
	_hp_bar_fill.visible = true
	remove_from_group("npc")
	add_to_group("enemy")
	for guard in get_tree().get_nodes_in_group("varek_guard"):
		guard.activate()

func take_damage(amount: int, is_crit: bool = false, knockback_dir: Vector2 = Vector2.ZERO) -> void:
	if _state == State.DEAD:
		return
	if _state == State.PASSIVE:
		_hp_bar_bg.visible   = true
		_hp_bar_fill.visible = true
		_state = State.COMBAT
	hp = maxi(0, hp - amount)
	_update_hp_bar()
	_flash_hit()
	_spawn_damage_number(amount, is_crit)
	AudioManager.play_sfx("crit" if is_crit else "hit")
	if knockback_dir != Vector2.ZERO:
		_knockback_vel = knockback_dir.normalized() * KNOCKBACK_SPEED
	GameManager.trigger_hitstop()
	if hp == 0:
		_on_death()

func _on_death() -> void:
	_state = State.DEAD
	set_physics_process(false)
	var player := _get_player()
	if player:
		player.gain_xp(xp_reward)
	var es:                    bool = I18nManager.get_language() == "es"
	var in_path_e:             bool = DialogueManager.get_flag("jeicok_dead") and DialogueManager.get_flag("varek_alliance")
	var no_meeting_jeicok:     bool = int(DialogueManager.get_flag("jeicok_talks")) == 0
	var already_knows_jeicok:  bool = DialogueManager.get_flag("knows_jeicok_name")
	var dying_es: Array
	var dying_en: Array
	if in_path_e:
		dying_es = [
			{"speaker": "VAREK", "text": "Al final…"},
			{"speaker": "VAREK", "text": "El Quince tenía razón sobre algo."},
		]
		dying_en = [
			{"speaker": "VAREK", "text": "In the end…"},
			{"speaker": "VAREK", "text": "The XV was right about one thing."},
		]
	elif no_meeting_jeicok and not already_knows_jeicok:
		dying_es = [
			{"speaker": "VAREK", "text": "Jeicok…"},
			{"speaker": "VAREK", "text": "Al final… tampoco viniste tú."},
		]
		dying_en = [
			{"speaker": "VAREK", "text": "Jeicok…"},
			{"speaker": "VAREK", "text": "In the end… you didn't come either."},
		]
	else:
		dying_es = [{"speaker": "VAREK", "text": "...Jeicok siempre supo... que volvería."}]
		dying_en = [{"speaker": "VAREK", "text": "...Jeicok always knew... I'd come back."}]
	DialogueManager.show_sequence(dying_es if es else dying_en)
	DialogueManager.dialogue_ended.connect(_after_death_dialogue, CONNECT_ONE_SHOT)

func _after_death_dialogue() -> void:
	DialogueManager.set_flag("varek_dead", true)
	if int(DialogueManager.get_flag("jeicok_talks")) == 0:
		DialogueManager.set_flag("varek_dead_before_meeting_jeicok", true)
		DialogueManager.set_flag("knows_jeicok_name", true)
	if DialogueManager.get_flag("varek_alliance"):
		DialogueManager.set_flag("jeicok_quest_state", 3)
	else:
		InventorySystem.add_or_drop("quince_armor", global_position)
	var player := _get_player()
	if player:
		SaveSystem.save(player)
	if DialogueManager.get_flag("jeicok_dead"):
		GameManager.trigger_quest_ending("E", 0.7)
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 0.0), 0.5)
	tween.tween_callback(queue_free)

# ── Visuals ───────────────────────────────────────────────────────────────────

func _update_hp_bar() -> void:
	_hp_bar_fill.size.x = BAR_WIDTH * (float(hp) / float(max_hp))

func _flash_hit() -> void:
	var tween := create_tween()
	tween.tween_property(_body_rect, "color", Color.WHITE, 0.05)
	tween.tween_property(_body_rect, "color", Color(0.18, 0.14, 0.22), 0.12)

func _spawn_damage_number(amount: int, is_crit: bool) -> void:
	var lbl := Label.new()
	lbl.text = str(amount) + ("!" if is_crit else "")
	lbl.add_theme_font_size_override("font_size", 16 if is_crit else 12)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.0) if is_crit else Color(1.0, 1.0, 1.0))
	lbl.position = Vector2(randf_range(-8.0, 8.0), -32.0)
	add_child(lbl)
	var tween := create_tween()
	tween.tween_property(lbl, "position", lbl.position + Vector2(randf_range(-6.0, 6.0), -42.0), 0.75)
	tween.parallel().tween_property(lbl, "modulate:a", 0.0, 0.75)
	tween.tween_callback(lbl.queue_free)

func _get_player() -> Node:
	var players := get_tree().get_nodes_in_group("player")
	return players[0] if players.size() > 0 else null
