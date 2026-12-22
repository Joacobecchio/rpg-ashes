extends Node

const RARITY_COLORS: Dictionary = {
	"common":    Color(0.78, 0.78, 0.78),
	"uncommon":  Color(0.28, 0.82, 0.28),
	"rare":      Color(0.22, 0.48, 1.00),
	"epic":      Color(0.65, 0.22, 0.90),
	"legendary": Color(1.00, 0.60, 0.08),
	"quest":     Color(0.28, 0.88, 0.75),
}

const ITEMS: Dictionary = {
	"ash_sword": {
		"name_es": "Espada de Ceniza", "name_en": "Ash Sword",
		"type": "weapon", "rarity": "uncommon",
		"desc_es": "Forjada con acero de las ruinas del Ashfall.",
		"desc_en": "Forged from steel salvaged in the Ashfall ruins.",
		"bonus": { "atk": 5, "dex": 1 },
	},
	"rusty_dagger": {
		"name_es": "Daga Oxidada", "name_en": "Rusty Dagger",
		"type": "weapon", "rarity": "common",
		"desc_es": "Vieja y gastada. Aun así, corta.",
		"desc_en": "Old and worn. Still cuts.",
		"bonus": { "atk": 2, "dex": 4 },
	},
	"leather_tunic": {
		"name_es": "Jubón de Cuero", "name_en": "Leather Tunic",
		"type": "chest", "rarity": "common",
		"desc_es": "Protección básica de cuero endurecido.",
		"desc_en": "Basic hardened leather protection.",
		"bonus": { "armor": 3, "vit": 1 },
	},
	"quince_armor": {
		"name_es": "Armadura del XV", "name_en": "Armor of the XV",
		"type": "chest", "rarity": "quest",
		"desc_es": "Rojo y blanco. La conseguiste solo, sin que nadie te la explicara.",
		"desc_en": "Red and white. You got here alone, with no one to explain it.",
		"bonus": { "armor": 8, "vit": 3, "atk": 2 },
		"quest_item": true,
	},
	"quince_armor_blessed": {
		"name_es": "Armadura del XV — Consagrada", "name_en": "Armor of the XV — Blessed",
		"type": "chest", "rarity": "quest",
		"desc_es": "Jeicok la sostuvo un momento antes de devolvértela. No dijo nada. No hacía falta.",
		"desc_en": "Jeicok held it for a moment before handing it back. He didn't say anything. He didn't need to.",
		"bonus": { "armor": 12, "vit": 5, "atk": 3 },
		"quest_item": true,
	},
	"quince_armor_tainted": {
		"name_es": "Armadura del XV — Manchada", "name_en": "Armor of the XV — Tainted",
		"type": "chest", "rarity": "quest",
		"desc_es": "Ese rojo ya no es el rojo del Quince. Varek la entregó sin decir nada. Ninguno de los dos dijo nada.",
		"desc_en": "That red isn't the red of the XV anymore. Varek handed it over without a word. Neither of you said anything.",
		"bonus": { "armor": 5, "vit": 1, "atk": 10 },
		"quest_item": true,
	},
	"insignia_xv": {
		"name_es": "Insignia del XV", "name_en": "Insignia of the XV",
		"type": "accessory", "rarity": "quest",
		"desc_es": "Símbolo de lealtad probada. La Casa del XV la reconoce.",
		"desc_en": "Symbol of proven loyalty. The House of the XV recognizes it.",
		"bonus": { "vit": 2, "armor": 2 },
		"quest_item": true,
	},
	"health_potion": {
		"name_es": "Poción de Salud", "name_en": "Health Potion",
		"type": "consumable", "rarity": "common",
		"desc_es": "Restaura 120 puntos de vida.",
		"desc_en": "Restores 120 hit points.",
		"heal": 120,
	},
}

const MAX_BAG := 12
const SLOTS   := ["weapon", "chest", "accessory"]

var bag:      Array      = []
var equipped: Dictionary = { "weapon": "", "chest": "", "accessory": "" }
var is_open:  bool       = false

var _ui:           Node         = null
var _notif_layer:  CanvasLayer  = null

signal inventory_changed
signal item_acquired(item_id: String)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	call_deferred("_create_ui")
	call_deferred("_create_notif_layer")

func _process(_delta: float) -> void:
	if not Input.is_action_just_pressed("inventory"):
		return
	if get_tree().get_nodes_in_group("player").is_empty():
		return
	if not DialogueManager.is_active():
		toggle_ui()

func _create_ui() -> void:
	var scene = load("res://scenes/ui/inventory/inventory_ui.tscn")
	if scene == null:
		return
	_ui = scene.instantiate()
	get_tree().root.add_child(_ui)

func toggle_ui() -> void:
	if _ui:
		is_open = !is_open
		_ui.visible = is_open

func add_item(item_id: String) -> bool:
	if bag.size() >= MAX_BAG or item_id not in ITEMS:
		return false
	bag.append(item_id)
	inventory_changed.emit()
	item_acquired.emit(item_id)
	return true

func equip(bag_idx: int) -> void:
	if bag_idx < 0 or bag_idx >= bag.size():
		return
	var item_id: String    = bag[bag_idx]
	var item:    Dictionary = ITEMS.get(item_id, {})
	var slot:    String    = item.get("type", "")
	if slot not in SLOTS:
		return
	var player := _get_player()
	if not player:
		return
	if equipped[slot] != "":
		_remove_bonuses(player, equipped[slot])
		bag.append(equipped[slot])
	equipped[slot] = item_id
	bag.remove_at(bag_idx)
	_apply_bonuses(player, item_id)
	_sync_quest_flags()
	inventory_changed.emit()

func unequip(slot: String) -> void:
	if slot not in SLOTS or equipped[slot] == "":
		return
	if bag.size() >= MAX_BAG:
		return
	var player := _get_player()
	if player:
		_remove_bonuses(player, equipped[slot])
	bag.append(equipped[slot])
	equipped[slot] = ""
	_sync_quest_flags()
	inventory_changed.emit()

func use_consumable(bag_idx: int) -> void:
	if bag_idx < 0 or bag_idx >= bag.size():
		return
	var item_id: String    = bag[bag_idx]
	var item:    Dictionary = ITEMS.get(item_id, {})
	if item.get("type") != "consumable":
		return
	var player := _get_player()
	if not player:
		return
	if item.has("heal"):
		player.heal(item["heal"])
	bag.remove_at(bag_idx)
	inventory_changed.emit()

func get_rarity_color(item_id: String) -> Color:
	var rarity: String = ITEMS.get(item_id, {}).get("rarity", "common")
	return RARITY_COLORS.get(rarity, RARITY_COLORS["common"])

func add_or_drop(item_id: String, world_position: Vector2) -> void:
	if not add_item(item_id):
		drop_item_at(item_id, world_position)

func drop_item_at(item_id: String, world_position: Vector2) -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	var dropped: Node = load("res://scenes/entities/items/dropped_item.gd").new()
	dropped.item_id = item_id
	scene.add_child(dropped)
	dropped.global_position = world_position + Vector2(randf_range(-18.0, 18.0), randf_range(-18.0, 18.0))

func show_bag_full_notification() -> void:
	if _notif_layer == null:
		return
	var es:  bool   = I18nManager.get_language() == "es"
	var msg: String = "Inventario lleno" if es else "Inventory full"
	var lbl := Label.new()
	lbl.text     = msg
	lbl.position = Vector2(20, 590 - _notif_layer.get_child_count() * 28)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35))
	_notif_layer.add_child(lbl)
	var tween := lbl.create_tween()
	tween.tween_property(lbl, "position:y", lbl.position.y - 50.0, 2.4)
	tween.parallel().tween_property(lbl, "modulate:a", 0.0, 1.2).set_delay(1.2)
	tween.tween_callback(lbl.queue_free)

func item_name(item_id: String) -> String:
	var item: Dictionary = ITEMS.get(item_id, {})
	var es: bool = I18nManager.get_language() == "es"
	return item.get("name_es" if es else "name_en", item_id)

func item_desc(item_id: String) -> String:
	var item: Dictionary = ITEMS.get(item_id, {})
	var es: bool = I18nManager.get_language() == "es"
	return item.get("desc_es" if es else "desc_en", "")

func reset() -> void:
	bag      = []
	equipped = { "weapon": "", "chest": "", "accessory": "" }
	_sync_quest_flags()
	inventory_changed.emit()

func get_save_data() -> Dictionary:
	return { "bag": bag.duplicate(), "equipped": equipped.duplicate() }

func load_save_data(data: Dictionary) -> void:
	bag      = data.get("bag", [])
	equipped = data.get("equipped", { "weapon": "", "chest": "", "accessory": "" })
	_sync_quest_flags()
	inventory_changed.emit()

# ── Notifications ─────────────────────────────────────────────────────────────

func _create_notif_layer() -> void:
	_notif_layer = CanvasLayer.new()
	_notif_layer.layer = 25
	get_tree().root.add_child(_notif_layer)
	item_acquired.connect(_on_item_acquired)

func _on_item_acquired(item_id: String) -> void:
	AudioManager.play_sfx("item_pickup", 0.03)
	if _notif_layer == null:
		return
	var es: bool   = I18nManager.get_language() == "es"
	var prefix: String = "Recibiste: " if es else "Received: "
	var lbl := Label.new()
	lbl.text     = prefix + item_name(item_id)
	lbl.position = Vector2(20, 590 - _notif_layer.get_child_count() * 28)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.55))
	_notif_layer.add_child(lbl)
	var tween := lbl.create_tween()
	tween.tween_property(lbl, "position:y", lbl.position.y - 50.0, 2.4)
	tween.parallel().tween_property(lbl, "modulate:a", 0.0, 1.2).set_delay(1.2)
	tween.tween_callback(lbl.queue_free)

# ── Internal ──────────────────────────────────────────────────────────────────

func _sync_quest_flags() -> void:
	var chest: String = equipped.get("chest", "")
	DialogueManager.set_flag("has_quince_armor", chest in ["quince_armor", "quince_armor_blessed", "quince_armor_tainted"])
	DialogueManager.set_flag("has_quince_mark",  equipped.get("accessory") == "insignia_xv")

func _apply_bonuses(player: Node, item_id: String) -> void:
	var bonus: Dictionary = ITEMS.get(item_id, {}).get("bonus", {})
	for key in bonus:
		if key in player.stats:
			player.stats[key] += bonus[key]
		if key == "vit":
			var hp_gain: int = bonus[key] * 5
			player.stats["max_hp"] += hp_gain
			player.stats["hp"]      = mini(player.stats["hp"] + hp_gain, player.stats["max_hp"])
	player.health_changed.emit(player.stats.hp, player.stats.max_hp)

func _remove_bonuses(player: Node, item_id: String) -> void:
	var bonus: Dictionary = ITEMS.get(item_id, {}).get("bonus", {})
	for key in bonus:
		if key in player.stats:
			player.stats[key] -= bonus[key]
		if key == "vit":
			var hp_loss: int = bonus[key] * 5
			player.stats["max_hp"] -= hp_loss
			player.stats["hp"]      = mini(player.stats["hp"], player.stats["max_hp"])
	player.health_changed.emit(player.stats.hp, player.stats.max_hp)

func _get_player() -> Node:
	var players := get_tree().get_nodes_in_group("player")
	return players[0] if players.size() > 0 else null
