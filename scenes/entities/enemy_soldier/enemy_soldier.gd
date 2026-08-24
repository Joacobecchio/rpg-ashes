extends CharacterBody3D

const _MODEL_PATH  := "res://assets/models/characters/soldier/soldier_idle.fbx"
const _ANIMS_PATH  := "res://assets/models/characters/animations/soldado/"
const _MODEL_SCALE := Vector3(0.628, 0.628, 0.628)

const SPEED          := 2.5
const GRAVITY        := -20.0
const HP_MAX         := 5
const STUCK_INTERVAL := 0.15
const STUCK_MIN_MOVE := 0.05

enum _State { WALKING, LOOKING }

var _hp           := HP_MAX
var _dead         := false
var _model:        Node3D
var _anim_player:  AnimationPlayer
var _current_anim := ""
var _state        := _State.WALKING
var _walk_dir      := Vector3.ZERO
var _walk_timer    := 0.0
var _walk_duration := 0.0
var _stuck_timer   := 0.0
var _stuck_pos     := Vector3.ZERO
var _look_anims    := ["looking_behind", "looking_down"]

func _ready() -> void:
	add_to_group("enemy")
	_load_model()
	_start_walk()

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	var pre_pos := global_position

	match _state:
		_State.WALKING:
			_walk_timer  += delta
			_stuck_timer += delta
			velocity.x = _walk_dir.x * SPEED
			velocity.z = _walk_dir.z * SPEED
			if _model:
				_model.rotation.y = lerp_angle(_model.rotation.y, atan2(_walk_dir.x, _walk_dir.z), 8.0 * delta)
			if _stuck_timer >= STUCK_INTERVAL:
				if global_position.distance_to(_stuck_pos) < STUCK_MIN_MOVE:
					var angle := randf() * TAU
					_walk_dir = Vector3(cos(angle), 0, sin(angle))
				_stuck_pos   = global_position
				_stuck_timer = 0.0
			if _walk_timer >= _walk_duration:
				velocity.x = 0
				velocity.z = 0
				_start_look()

		_State.LOOKING:
			velocity.x = 0
			velocity.z = 0
			if _anim_player and not _anim_player.is_playing():
				_start_walk()

	move_and_slide()

	# Prevenir desplazamiento externo: restaurar posición XZ si fue empujado
	var intended_xz := Vector3(velocity.x, 0, velocity.z)
	if intended_xz.length_squared() < 0.01:
		# Estaba quieto — restaurar completamente
		global_position.x = pre_pos.x
		global_position.z = pre_pos.z
	else:
		# Estaba caminando — solo permitir movimiento en la dirección intencionada
		var intended_move := intended_xz.normalized() * SPEED * delta
		global_position.x = pre_pos.x + intended_move.x
		global_position.z = pre_pos.z + intended_move.z

func _start_walk() -> void:
	_walk_duration = randf_range(1.0, 10.0)
	_walk_timer    = 0.0
	_stuck_timer   = 0.0
	_stuck_pos     = global_position
	var angle      := randf() * TAU
	_walk_dir      = Vector3(cos(angle), 0, sin(angle))
	_state         = _State.WALKING
	_current_anim  = ""
	_play("walk")

func _start_look() -> void:
	_state        = _State.LOOKING
	_current_anim = ""
	var look: String = _look_anims[randi() % _look_anims.size()]
	_play(look)

func _play(anim: String) -> void:
	if _current_anim == anim or not _anim_player:
		return
	if not _anim_player.get_animation_library("").has_animation(anim):
		return
	_current_anim = anim
	_anim_player.play(anim)

func take_damage(amount: int) -> void:
	if _dead:
		return
	_hp -= amount
	_flash()
	if _hp <= 0:
		_die()

func _flash() -> void:
	if not _model:
		return
	for mi in _find_all(_model, "MeshInstance3D"):
		var mesh := mi as MeshInstance3D
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_surface_override_material(i) as StandardMaterial3D
			if mat:
				var orig := mat.albedo_color
				mat.albedo_color = Color(1, 1, 1)
				await get_tree().create_timer(0.1).timeout
				if is_instance_valid(self) and mat:
					mat.albedo_color = orig

func _die() -> void:
	_dead = true
	await get_tree().create_timer(0.5).timeout
	queue_free()

# ── Carga del modelo ─────────────────────────────────────────────────────────

func _load_model() -> void:
	var base := load(_MODEL_PATH) as PackedScene
	if not base:
		push_error("EnemySoldier: no se pudo cargar el modelo")
		return
	_model = base.instantiate()
	add_child(_model)
	_model.scale = _MODEL_SCALE
	_apply_textures(_model)
	_anim_player = _find_anim_player(_model)
	if not _anim_player:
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
	var files := {
		"walk":           "walk.fbx",
		"looking_behind": "looking_behind.fbx",
		"looking_down":   "looking_down.fbx",
	}
	for anim_name in files:
		var scene := load(_ANIMS_PATH + files[anim_name]) as PackedScene
		if not scene:
			continue
		var inst := scene.instantiate()
		var ap   := _find_anim_player(inst)
		if ap:
			var src       := ap.get_animation_library("")
			var src_names := src.get_animation_list()
			var src_target: String = "mixamo_com" if src.has_animation("mixamo_com") else (src_names[0] if src_names.size() > 0 else "")
			if src_target != "":
				var anim := src.get_animation(src_target).duplicate() as Animation
				# walk loopeа, las de mirar no
				anim.loop_mode = Animation.LOOP_LINEAR if anim_name == "walk" else Animation.LOOP_NONE
				_strip_root_motion(anim)
				lib.add_animation(anim_name, anim)
		inst.queue_free()

func _apply_textures(root: Node3D) -> void:
	var textures := [
		load("res://assets/models/characters/textures/soldier/ID01_Base_color.png") as Texture2D,
		load("res://assets/models/characters/textures/soldier/ID02_Base_color.png") as Texture2D,
		load("res://assets/models/characters/textures/soldier/ID03_Base_color.png") as Texture2D,
	]
	var meshes := _find_all(root, "MeshInstance3D")
	for idx in meshes.size():
		var mi := meshes[idx] as MeshInstance3D
		if not mi.mesh:
			continue
		mi.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 400, 400))
		for i in mi.mesh.get_surface_count():
			var mat           := StandardMaterial3D.new()
			mat.albedo_color   = Color(1, 1, 1)
			mat.albedo_texture = textures[mini(idx, textures.size() - 1)]
			mat.roughness      = 0.8
			mat.metallic       = 0.3
			mi.set_surface_override_material(i, mat)

func _strip_root_motion(anim: Animation) -> void:
	var i := 0
	while i < anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_POSITION_3D:
			if "Hips" in str(anim.track_get_path(i)):
				anim.remove_track(i)
				continue
		i += 1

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
