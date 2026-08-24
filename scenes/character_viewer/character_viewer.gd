extends Node3D

const _ANIMS_PATH := "res://assets/models/characters/animations/male/"
const _TEXTURE    := "res://assets/models/characters/textures/MaleBaseColor.png"

const _ANIM_FILES := {
	"idle":               "idle.fbx",
	"run":                "run.fbx",
	"walk":               "walk.fbx",
	"walk_start":         "walk_start.fbx",
	"walk_stop":          "walk_stop.fbx",
	"walk_combat":        "walk_combat.fbx",
	"walk_sword_shield":  "walk_sword_shield.fbx",
	"walk_backwards":     "walk_backwards.fbx",
	"attack_slash":       "attack_slash.fbx",
	"death":              "death.fbx",
}

var _character:   Node3D
var _camera:      Camera3D
var _anim_player: AnimationPlayer
var _anim_keys:   Array
var _anim_index := 0

const _CAM_OFFSET        := Vector3(3, 7.29, 3)
const _CAM_TARGET_OFFSET := Vector3(0, 0.85, 0)

func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_setup_camera()
	_setup_floor()
	_load_character()

func _process(_delta: float) -> void:
	if not _character or not _camera:
		return
	var target := _character.global_position + _CAM_TARGET_OFFSET
	_camera.global_position = _character.global_position + _CAM_OFFSET
	_camera.look_at(target, Vector3.UP)

# ── Cámara isométrica ────────────────────────────────────────────────────────

func _setup_camera() -> void:
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size       = 7.875
	add_child(_camera)
	_camera.make_current()
	_camera.position = _CAM_OFFSET
	_camera.look_at(_CAM_TARGET_OFFSET, Vector3.UP)

# ── Iluminación dark fantasy ─────────────────────────────────────────────────

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode      = Environment.BG_COLOR
	env.background_color     = Color(0.03, 0.02, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color  = Color(0.15, 0.12, 0.18)
	env.ambient_light_energy = 0.4
	env.tonemap_mode         = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure     = 1.1
	env.glow_enabled         = true
	env.glow_normalized      = true
	env.glow_intensity       = 0.4
	env.glow_bloom           = 0.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _setup_lighting() -> void:
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 30, 0)
	moon.light_color      = Color(0.65, 0.70, 0.85)
	moon.light_energy     = 0.9
	moon.shadow_enabled   = true
	add_child(moon)

	var torch := OmniLight3D.new()
	torch.position         = Vector3(2.0, 1.5, 1.0)
	torch.light_color      = Color(1.0, 0.55, 0.15)
	torch.light_energy     = 4.0
	torch.omni_range       = 6.0
	add_child(torch)

	var fill := OmniLight3D.new()
	fill.position          = Vector3(-2.0, 2.0, -1.5)
	fill.light_color       = Color(0.3, 0.35, 0.5)
	fill.light_energy      = 1.2
	fill.omni_range        = 7.0
	add_child(fill)

func _setup_floor() -> void:
	var mesh_inst    := MeshInstance3D.new()
	var plane        := PlaneMesh.new()
	plane.size        = Vector2(6, 6)
	var mat          := StandardMaterial3D.new()
	mat.albedo_color  = Color(0.12, 0.10, 0.09)
	mat.roughness     = 0.95
	plane.material    = mat
	mesh_inst.mesh    = plane
	add_child(mesh_inst)

# ── Personaje + animaciones ───────────────────────────────────────────────────

func _load_character() -> void:
	var base := load(_ANIMS_PATH + "idle.fbx") as PackedScene
	if not base:
		push_error("CharacterViewer: no se pudo cargar idle.fbx")
		return

	_character = base.instantiate()
	add_child(_character)
	_character.scale = Vector3(155, 155, 155)
	_character.rotation_degrees.y = 180.0

	_apply_texture(_character)

	_anim_player = _find_anim_player(_character)
	if not _anim_player:
		push_error("CharacterViewer: no se encontró AnimationPlayer")
		return

	print("AnimationPlayer encontrado: ", _anim_player.name)
	var lib := _anim_player.get_animation_library("")
	print("Animaciones en idle.fbx: ", lib.get_animation_list())

	# Renombrar "mixamo_com" → "idle" en la librería base
	if lib.has_animation("mixamo_com"):
		var anim := lib.get_animation("mixamo_com")
		lib.add_animation("idle", anim)
		lib.remove_animation("mixamo_com")

	_load_all_animations()
	_anim_keys = _anim_player.get_animation_library("").get_animation_list()
	print("Total animaciones cargadas: ", _anim_keys)
	_anim_player.play("idle")

func _apply_texture(root: Node3D) -> void:
	var tex := load(_TEXTURE) as Texture2D
	for mesh in _find_all(root, "MeshInstance3D"):
		var mi := mesh as MeshInstance3D
		if not mi.mesh:
			continue
		# Forzar AABB grande para que no sea culled con scale 0.01
		mi.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 400, 400))
		for i in mi.mesh.get_surface_count():
			var mat             := StandardMaterial3D.new()
			mat.albedo_color     = Color(1, 1, 1)
			mat.albedo_texture   = tex
			mat.roughness        = 0.8
			mat.metallic         = 0.0
			mi.set_surface_override_material(i, mat)

func _load_all_animations() -> void:
	var lib := _anim_player.get_animation_library("")
	for anim_name in _ANIM_FILES:
		if anim_name == "idle":
			continue
		if lib.has_animation(anim_name):
			continue
		var scene := load(_ANIMS_PATH + _ANIM_FILES[anim_name]) as PackedScene
		if not scene:
			push_warning("No se pudo cargar: %s" % _ANIM_FILES[anim_name])
			continue
		var inst := scene.instantiate()
		var ap   := _find_anim_player(inst)
		if ap:
			var src_lib := ap.get_animation_library("")
			# Mixamo siempre nombra "mixamo_com" — tomamos la primera animación
			var names := src_lib.get_animation_list()
			if names.size() > 0:
				lib.add_animation(anim_name, src_lib.get_animation(names[0]))
		inst.queue_free()

# ── Input: Espacio cambia animación ─────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE and _anim_player:
			_anim_index = (_anim_index + 1) % _anim_keys.size()
			var next: String = _anim_keys[_anim_index]
			_anim_player.play(next)
			print("Animación: ", next)

# ── Helpers ──────────────────────────────────────────────────────────────────

func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for child in root.get_children():
		var result := _find_anim_player(child)
		if result:
			return result
	return null

func _print_tree(node: Node, depth: int) -> void:
	var indent := "  ".repeat(depth)
	var pos := ""
	if node is Node3D:
		pos = " pos=%s scale=%s" % [node.position, node.scale]
	print(indent + node.name + " [" + node.get_class() + "]" + pos)
	for child in node.get_children():
		_print_tree(child, depth + 1)

func _find_all(root: Node, class_name_str: String) -> Array:
	var result := []
	if root.get_class() == class_name_str:
		result.append(root)
	for child in root.get_children():
		result.append_array(_find_all(child, class_name_str))
	return result
