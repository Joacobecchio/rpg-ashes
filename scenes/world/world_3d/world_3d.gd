extends Node3D

const _CAM_OFFSET        := Vector3(3, 7.29, 3)
const _CAM_TARGET_OFFSET := Vector3(0, 0.85, 0)

var _camera: Camera3D
var _player: CharacterBody3D

func _ready() -> void:
	_setup_environment()
	_setup_lighting()
	_setup_floor()
	_setup_landmarks()
	_setup_camera()
	_player = $Player3D

func _process(_delta: float) -> void:
	if not _player or not _camera:
		return
	var target := _player.global_position + _CAM_TARGET_OFFSET
	_camera.global_position = _player.global_position + _CAM_OFFSET
	_camera.look_at(target, Vector3.UP)

# ── Cámara ────────────────────────────────────────────────────────────────────

func _setup_camera() -> void:
	_camera = $Camera3D
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size       = 7.875
	_camera.position   = _CAM_OFFSET
	_camera.look_at(_CAM_TARGET_OFFSET, Vector3.UP)

# ── Entorno dark fantasy ──────────────────────────────────────────────────────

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
	torch.position     = Vector3(2.0, 1.5, 1.0)
	torch.light_color  = Color(1.0, 0.55, 0.15)
	torch.light_energy = 4.0
	torch.omni_range   = 6.0
	add_child(torch)

	var fill := OmniLight3D.new()
	fill.position     = Vector3(-2.0, 2.0, -1.5)
	fill.light_color  = Color(0.3, 0.35, 0.5)
	fill.light_energy = 1.2
	fill.omni_range   = 7.0
	add_child(fill)

# ── Landmarks de referencia (placeholder hasta tener assets 3D) ──────────────

func _setup_landmarks() -> void:
	var positions := [
		Vector3(5, 0, 0), Vector3(-5, 0, 0), Vector3(0, 0, 5), Vector3(0, 0, -5),
		Vector3(8, 0, 8), Vector3(-8, 0, 8), Vector3(8, 0, -8), Vector3(-8, 0, -8),
		Vector3(15, 0, 0), Vector3(-15, 0, 0), Vector3(0, 0, 15), Vector3(0, 0, -15),
	]
	for pos in positions:
		var mi  := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.6, randf_range(1.2, 2.5), 0.6)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.25, 0.20, 0.16)
		mat.roughness    = 0.9
		box.material     = mat
		mi.mesh          = box
		mi.position      = pos + Vector3(0, box.size.y * 0.5, 0)
		add_child(mi)

# ── Suelo ─────────────────────────────────────────────────────────────────────

func _setup_floor() -> void:
	var mi   := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(100, 100)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.10, 0.09)
	mat.roughness    = 0.95
	mesh.material    = mat
	mi.mesh          = mesh
	add_child(mi)

	var body  := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box   := BoxShape3D.new()
	box.size          = Vector3(200, 1, 200)
	shape.shape       = box
	shape.position    = Vector3(0, -0.5, 0)
	body.add_child(shape)
	add_child(body)
