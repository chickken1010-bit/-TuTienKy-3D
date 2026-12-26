extends CharacterBody3D

@export var walk_speed := 6.8
@export var acceleration := 20.0
@export var air_control := 0.42
@export var jump_velocity := 8.2
@export var gravity := 22.0
var move_input := Vector2.ZERO
var camera_yaw := 0.0
var flying := false
var anim_clock := 0.0
var body_mesh: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.72
	collision.shape = shape
	collision.position.y = 0.88
	add_child(collision)
	_build_avatar()

func _mat(color: Color, roughness := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = 0.04
	return m

func _ellipsoid(parent: Node3D, scale: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	node.mesh = mesh
	node.scale = scale
	node.position = pos
	node.material_override = _mat(color)
	parent.add_child(node)
	return node

func _build_avatar() -> void:
	body_mesh = Node3D.new()
	body_mesh.position.y = 0.92
	add_child(body_mesh)
	_ellipsoid(body_mesh, Vector3(0.66, 0.9, 0.38), Color("#f0eee9"), Vector3(0, 0, 0))
	_ellipsoid(body_mesh, Vector3(0.72, 0.52, 0.42), Color("#3477a8"), Vector3(0, -0.1, 0))
	_ellipsoid(body_mesh, Vector3(0.44, 0.46, 0.42), Color("#f2c8a7"), Vector3(0, 0.72, 0))
	_ellipsoid(body_mesh, Vector3(0.47, 0.25, 0.46), Color("#28374f"), Vector3(0, 0.92, -0.02))
	left_arm = Node3D.new()
	right_arm = Node3D.new()
	left_arm.position = Vector3(-0.43, 0.22, 0)
	right_arm.position = Vector3(0.43, 0.22, 0)
	body_mesh.add_child(left_arm)
	body_mesh.add_child(right_arm)
	_ellipsoid(left_arm, Vector3(0.2, 0.62, 0.22), Color("#e8e5dc"), Vector3(0, -0.2, 0))
	_ellipsoid(right_arm, Vector3(0.2, 0.62, 0.22), Color("#e8e5dc"), Vector3(0, -0.2, 0))
	left_leg = Node3D.new()
	right_leg = Node3D.new()
	left_leg.position = Vector3(-0.19, -0.5, 0)
	right_leg.position = Vector3(0.19, -0.5, 0)
	body_mesh.add_child(left_leg)
	body_mesh.add_child(right_leg)
	for leg in [left_leg, right_leg]:
		_ellipsoid(leg, Vector3(0.22, 0.72, 0.25), Color("#263c58"), Vector3(0, -0.2, 0))
		_ellipsoid(leg, Vector3(0.24, 0.16, 0.36), Color("#d8b98d"), Vector3(0, -0.57, -0.06))

func _physics_process(delta: float) -> void:
	anim_clock += delta
	var input_dir := move_input
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D): input_dir.x += 1.0
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S): input_dir.y += 1.0
	input_dir = input_dir.limit_length(1.0)
	var forward := Vector3(sin(camera_yaw), 0, cos(camera_yaw))
	var right := Vector3(forward.z, 0, -forward.x)
	var dir := (right * input_dir.x - forward * input_dir.y).normalized()
	var control := 1.0 if is_on_floor() else air_control
	var target := dir * walk_speed
	velocity.x = move_toward(velocity.x, target.x, acceleration * control * delta)
	velocity.z = move_toward(velocity.z, target.z, acceleration * control * delta)
	if flying:
		velocity.y = 0.0
		velocity.x *= 0.995
		velocity.z *= 0.995
	else:
		if not is_on_floor():
			velocity.y -= gravity * delta
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity
	move_and_slide()
	if dir.length() > 0.08:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 12.0)
	var moving := Vector2(velocity.x, velocity.z).length() > 0.6
	var swing := sin(anim_clock * 10.5) * 0.48 if moving else 0.0
	left_leg.rotation.x = swing
	right_leg.rotation.x = -swing
	left_arm.rotation.x = -swing * 0.72
	right_arm.rotation.x = swing * 0.72
	body_mesh.position.y = 0.92 + (absf(sin(anim_clock * 10.5)) * 0.045 if moving else 0.0)
