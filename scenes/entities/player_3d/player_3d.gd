extends CharacterBody3D

const _ANIMS_PATH  := "res://assets/models/characters/animations/male/"
const _TEXTURE     := "res://assets/models/characters/textures/MaleBaseColor.png"
const _MODEL_SCALE := Vector3(155, 155, 155)

const SPEED_WALK := 4.0
const SPEED_RUN  := 8.0
const GRAVITY    := -20.0
const ROT_SPEED  := 12.0

const _DIR_FORWARD := Vector3(-1, 0, -1) * 0.7071067811865476
const _DIR_RIGHT   := Vector3( 1, 0, -1) * 0.7071067811865476

enum _State { IDLE, MOVING, ATTACKING }

var _model:        Node3D
var _anim_player:  AnimationPlayer
var _current_anim: String = ""
var _state        := _State.IDLE
var _hitbox:       Area3D

func _ready() -> void:
	add_to_group("player")
	_load_character()
	_setup_hitbox()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	# Mantener hitbox delante del personaje
	if _hitbox and _model:
		var fwd := Vector3(sin(_model.rotation.y), 0, cos(_model.rotation.y))
		_hitbox.position = fwd * 1.5 + Vector3(0, 0.85, 0)

	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):    dir += _DIR_FORWARD
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):  dir -= _DIR_FORWARD
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"): dir += _DIR_RIGHT
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):  dir -= _DIR_RIGHT

	var running := Input.is_key_pressed(KEY_SHIFT)
	var speed   := SPEED_RUN if running else SPEED_WALK

	if _state == _State.ATTACKING:
		velocity.x = move_toward(velocity.x, 0, speed * 2)
		velocity.z = move_toward(velocity.z, 0, speed * 2)
		if not _anim_player.is_playing():
			_state = _State.IDLE
		move_and_slide()
		return

	if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ui_accept"):
		_state = _State.ATTACKING
		velocity.x = 0
		velocity.z = 0
		_current_anim = ""
		_play("attack_slash")
		_hitbox.monitoring = true
		get_tree().create_timer(0.45).timeout.connect(
			func(): if is_instance_valid(_hitbox): _hitbox.monitoring = false
		)
		move_and_slide()
		return

	if dir.length_squared() > 0.01:
		dir = dir.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		if _model:
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(dir.x, dir.z), ROT_SPEED * delta)
		_state = _State.MOVING
		_play("run" if running else "walk")
	else:
		velocity.x = move_toward(velocity.x, 0, speed * 2)
		velocity.z = move_toward(velocity.z, 0, speed * 2)
		_state = _State.IDLE
		_play("idle")

	move_and_slide()

func _play(anim: String) -> void:
	if _current_anim == anim or not _anim_player:
		return
	_current_anim = anim
	_anim_player.play(anim)

# ── Hitbox de ataque ──────────────────────────────────────────────────────────

func _setup_hitbox() -> void:
	_hitbox = Area3D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask  = 2 | 4
	_hitbox.monitoring      = false
	add_child(_hitbox)
	var shape  := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius  = 1.2
	shape.shape    = sphere
	_hitbox.add_child(shape)
	_hitbox.body_entered.connect(_on_hit)

func _on_hit(body: Node) -> void:
	if body.is_in_group("enemy"):
		body.take_damage(1)

# ── Carga del modelo ─────────────────────────────────────────────────────────

func _load_character() -> void:
	var base := load(_ANIMS_PATH + "idle.fbx") as PackedScene
	if not base:
		push_error("Player3D: no se pudo cargar idle.fbx")
		return
	_model = base.instantiate()
	add_child(_model)
	_model.scale    = _MODEL_SCALE
	_model.rotation.y = atan2(_DIR_FORWARD.x, _DIR_FORWARD.z)
	_apply_texture(_model)
	_anim_player = _find_anim_player(_model)
	if not _anim_player:
		push_error("Player3D: no se encontró AnimationPlayer")
		return
	var lib := _anim_player.get_animation_library("")
	if lib.has_animation("mixamo_com"):
		var anim := lib.get_animation("mixamo_com").duplicate() as Animation
		anim.loop_mode = Animation.LOOP_LINEAR
		_strip_root_motion(anim)
		lib.add_animation("idle", anim)
		lib.remove_animation("mixamo_com")
	_load_anims(lib)
	_anim_player.play("idle")
	_current_anim = "idle"

func _load_anims(lib: AnimationLibrary) -> void:
	var files := {"walk": "walk.fbx", "run": "run.fbx", "attack_slash": "attack_slash.fbx"}
	for anim_name in files:
		var scene := load(_ANIMS_PATH + files[anim_name]) as PackedScene
		if not scene:
			continue
		var inst := scene.instantiate()
		var ap   := _find_anim_player(inst)
		if ap:
			var src   := ap.get_animation_library("")
			var names := src.get_animation_list()
			if names.size() > 0:
				var anim := src.get_animation(names[0]).duplicate() as Animation
				anim.loop_mode = Animation.LOOP_LINEAR if anim_name in ["walk", "run"] else Animation.LOOP_NONE
				_strip_root_motion(anim)
				lib.add_animation(anim_name, anim)
		inst.queue_free()

func _strip_root_motion(anim: Animation) -> void:
	var i := 0
	while i < anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
			if "Hips" in str(anim.track_get_path(i)):
				anim.remove_track(i)
				continue
		i += 1

func _apply_texture(root: Node3D) -> void:
	var tex := load(_TEXTURE) as Texture2D
	for mesh in _find_all(root, "MeshInstance3D"):
		var mi := mesh as MeshInstance3D
		if not mi.mesh:
			continue
		mi.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 400, 400))
		for i in mi.mesh.get_surface_count():
			var mat           := StandardMaterial3D.new()
			mat.albedo_color   = Color(1, 1, 1)
			mat.albedo_texture = tex
			mat.roughness      = 0.8
			mat.metallic       = 0.0
			mi.set_surface_override_material(i, mat)

func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var r := _find_anim_player(child)
		if r:
			return r
	return null

func _find_all(root: Node, class_name_str: String) -> Array:
	var result := []
	if root.get_class() == class_name_str:
		result.append(root)
	for child in root.get_children():
		result.append_array(_find_all(child, class_name_str))
	return result
