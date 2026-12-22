extends CharacterBody2D

signal health_changed(current: int, maximum: int)
signal mp_changed(current: int, maximum: int)
signal xp_changed(current: int, to_next: int)
signal level_up(new_level: int)

const SPEED        := 200.0
const SPRINT_SPEED := 320.0
const ATTACK_RANGE := 60.0

var stats: Dictionary = {}
var _anim_sprite: AnimatedSprite2D = null
var _sprite_layers: Array[AnimatedSprite2D] = []
var _attacking: bool   = false
var _facing:    String = "down"

func _ready() -> void:
	add_to_group("player")
	if GameManager.has_runtime_stats():
		stats = GameManager.get_runtime_stats()
	else:
		var pd := GameManager.get_player_data()
		if pd.is_empty():
			stats = StatsSystem.create_character("human", "warrior", "ashen_order")
		else:
			stats = StatsSystem.create_character(pd.get("race", "human"), pd.get("char_class", "warrior"), pd.get("faction", "ashen_order"))
			if pd.has("name"):
				stats["name"] = pd["name"]
	_apply_save_if_exists()
	GameManager.set_runtime_stats(stats)
	_setup_sprite()

func _apply_save_if_exists() -> void:
	if GameManager.save_applied:
		return
	var data := SaveSystem.load_data()
	if data.is_empty():
		GameManager.save_applied = true
		return
	if data.has("stats"):
		stats = data["stats"]
	if data.has("position") and data.get("scene", "") == get_tree().current_scene.scene_file_path:
		global_position = Vector2(data["position"]["x"], data["position"]["y"])
	if data.has("inventory"):
		InventorySystem.load_save_data(data["inventory"])
	if data.has("flags"):
		DialogueManager.reset()
		for key in data["flags"]:
			DialogueManager.flags[key] = data["flags"][key]
	GameManager.save_applied = true


func _physics_process(_delta: float) -> void:
	if InventorySystem.is_open or DialogueManager.is_active():
		velocity = Vector2.ZERO
		move_and_slide()
		_update_animation(Vector2.ZERO)
		return
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else SPEED
	velocity = direction * speed
	move_and_slide()
	_update_animation(direction)
	if Input.is_action_just_pressed("attack"):
		_try_attack()

func _update_animation(direction: Vector2) -> void:
	if _sprite_layers.is_empty() or _attacking:
		return
	var anim: String
	var flip := false
	if direction == Vector2.ZERO:
		anim = "idle"
	elif abs(direction.x) >= abs(direction.y):
		anim   = "walk_side"
		flip   = direction.x < 0
		_facing = "left" if flip else "right"
	else:
		if direction.y < 0:
			anim    = "walk_up"
			_facing = "up"
		else:
			anim    = "walk_down"
			_facing = "down"
	for sprite in _sprite_layers:
		sprite.flip_h = flip
		if sprite.animation != anim:
			sprite.play(anim)

func _try_attack() -> void:
	if _attacking:
		return
	_attacking = true
	var anim: String
	var flip := false
	match _facing:
		"up":    anim = "attack_up"
		"left":  anim = "attack_side"; flip = true
		"right": anim = "attack_side"
		_:       anim = "attack_down"
	for sprite in _sprite_layers:
		sprite.flip_h = flip
		if sprite.sprite_frames.has_animation(anim):
			sprite.play(anim)
		else:
			sprite.play("idle")
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if global_position.distance_to(enemy.global_position) <= ATTACK_RANGE:
			var is_crit := StatsSystem.roll_crit(stats)
			var dmg     := StatsSystem.compute_damage(stats, is_crit)
			enemy.take_damage(dmg, is_crit)

func _on_attack_finished() -> void:
	_attacking = false

func take_damage(amount: int) -> void:
	StatsSystem.apply_damage(stats, amount)
	health_changed.emit(stats.hp, stats.max_hp)
	if not StatsSystem.is_alive(stats):
		_on_death()

func heal(amount: int) -> void:
	stats.hp = mini(stats.hp + amount, stats.max_hp)
	health_changed.emit(stats.hp, stats.max_hp)

func gain_xp(amount: int) -> void:
	var leveled_up := StatsSystem.gain_xp(stats, amount)
	xp_changed.emit(stats.xp, stats.xp_to_next)
	if leveled_up:
		level_up.emit(stats.level)
		health_changed.emit(stats.hp, stats.max_hp)
		mp_changed.emit(stats.mp, stats.max_mp)
		SaveSystem.save(self)

func _on_death() -> void:
	SaveSystem.delete_save()
	Transition.to_scene("res://scenes/ui/main_menu/main_menu.tscn")

func _setup_sprite() -> void:
	const MANA := "res://assets/images/characters/mana-seed/FREE Mana Seed Character Base Demo 2.0/"
	const P1   := MANA + "char_a_p1/"
	const ONE3 := MANA + "char_a_pONE3/"
	const FW   := 64
	const FH   := 64

	# [walk_path, attack_path] per paper-doll layer
	var layer_data: Array = [
		[P1   + "char_a_p1_0bas_humn_v01.png",       ONE3 + "char_a_pONE3_0bas_humn_v01.png"],
		[P1   + "1out/char_a_p1_1out_pfpn_v01.png",  ONE3 + "1out/char_a_pONE3_1out_pfpn_v01.png"],
		[P1   + "1out/char_a_p1_1out_fstr_v01.png",  ONE3 + "1out/char_a_pONE3_1out_fstr_v01.png"],
	]

	for data in layer_data:
		var walk_tex   := load(data[0]) as Texture2D
		var attack_tex := load(data[1]) as Texture2D
		if not walk_tex:
			continue

		var sprite         := AnimatedSprite2D.new()
		sprite.position     = Vector2(0, -8)
		sprite.scale        = Vector2(1.9, 1.9)
		var frames          := SpriteFrames.new()

		# Idle (stand pose, facing south)
		frames.add_animation("idle")
		frames.set_animation_loop("idle", true)
		frames.set_animation_speed("idle", 1.0)
		var f               := AtlasTexture.new()
		f.atlas              = walk_tex
		f.region             = Rect2(0, 0, FW, FH)
		frames.add_frame("idle", f)

		# Walk — p1: South(256) North(320) Side(384)
		_load_anim_row(frames, walk_tex, "walk_down", 256, FW, FH, 6, 7.5,  true)
		_load_anim_row(frames, walk_tex, "walk_up",   320, FW, FH, 6, 7.5,  true)
		_load_anim_row(frames, walk_tex, "walk_side", 384, FW, FH, 6, 7.5,  true)

		# Attack — pONE3 slash_1: South(0) North(64) Side(128), 3 frames each
		if attack_tex:
			_load_anim_row(frames, attack_tex, "attack_down", 0,   FW, FH, 3, 12.0, false)
			_load_anim_row(frames, attack_tex, "attack_up",   64,  FW, FH, 3, 12.0, false)
			_load_anim_row(frames, attack_tex, "attack_side", 128, FW, FH, 3, 12.0, false)

		sprite.sprite_frames = frames
		sprite.play("idle")
		add_child(sprite)
		_sprite_layers.append(sprite)

	if not _sprite_layers.is_empty():
		_anim_sprite = _sprite_layers[0]
		_anim_sprite.animation_finished.connect(_on_attack_finished)

func _load_anim_row(frames: SpriteFrames, tex: Texture2D, anim_name: String, y_off: int, fw: int, fh: int, n: int, fps: float, loop: bool) -> void:
	frames.add_animation(anim_name)
	frames.set_animation_loop(anim_name, loop)
	frames.set_animation_speed(anim_name, fps)
	for i in n:
		var a        := AtlasTexture.new()
		a.atlas       = tex
		a.region      = Rect2(i * fw, y_off, fw, fh)
		frames.add_frame(anim_name, a)
