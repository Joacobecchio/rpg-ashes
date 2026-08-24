extends CharacterBody3D

const SPEED       := 2.5
const GRAVITY     := -20.0
const HP_MAX      := 3
const CHASE_RANGE := 14.0
const STOP_RANGE  := 1.4

var _hp     := HP_MAX
var _dead   := false
var _player: Node3D
var _mesh:   MeshInstance3D

func _ready() -> void:
	add_to_group("enemy")
	_player = get_tree().get_first_node_in_group("player")
	_mesh   = $MeshInstance3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.7, 0.1, 0.08)
	mat.roughness    = 0.8
	_mesh.set_surface_override_material(0, mat)

func _physics_process(delta: float) -> void:
	if _dead or not _player:
		return
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	var dist := global_position.distance_to(_player.global_position)
	if dist < CHASE_RANGE and dist > STOP_RANGE:
		var dir := (_player.global_position - global_position)
		dir.y = 0
		dir = dir.normalized()
		velocity.x = dir.x * SPEED
		velocity.z = dir.z * SPEED
		rotation.y = atan2(dir.x, dir.z)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED * 2)
		velocity.z = move_toward(velocity.z, 0, SPEED * 2)

	move_and_slide()

func take_damage(amount: int) -> void:
	if _dead:
		return
	_hp -= amount
	_flash()
	if _hp <= 0:
		_die()

func _flash() -> void:
	if not _mesh:
		return
	var mat := _mesh.get_surface_override_material(0) as StandardMaterial3D
	if mat:
		var orig := mat.albedo_color
		mat.albedo_color = Color(1, 1, 1)
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(self) and mat:
			mat.albedo_color = orig

func _die() -> void:
	_dead = true
	if _mesh:
		(_mesh.get_surface_override_material(0) as StandardMaterial3D).albedo_color = Color(0.1, 0.1, 0.1)
	await get_tree().create_timer(0.4).timeout
	queue_free()
