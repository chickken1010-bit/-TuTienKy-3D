extends CharacterBody3D

@export var walk_speed := 7.2
@export var sprint_speed := 10.5
@export var acceleration := 24.0
@export var air_control := 0.5
@export var jump_velocity := 8.6
@export var gravity := 22.0
@export var fly_speed := 7.0

var move_input := Vector2.ZERO
var camera_yaw := 0.0
var flying := false
var fly_vertical := 0.0
var dash_requested := false
var anim_clock := 0.0
var dash_cooldown := 0.0
var body_mesh: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D
var hair: Node3D

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.72
	collision.shape = shape
	collision.position.y = 0.88
	add_child(collision)
	_build_avatar()

func _mat(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _ellipsoid(parent: Node3D, size: Vector3, color: Color, pos: Vector3, roughness := 0.8) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	node.mesh = mesh
	node.scale = size
	node.position = pos
	node.material_override = _mat(color, roughness)
	parent.add_child(node)
	return node

func _build_avatar() -> void:
	body_mesh = Node3D.new()
	body_mesh.position.y = 0.92
	add_child(body_mesh)
	# Layered robe silhouette, face, hair and waist sash.
	_ellipsoid(body_mesh, Vector3(0.68, 0.92, 0.42), Color("#e9e4dc"), Vector3(0, 0.0, 0))
	_ellipsoid(body_mesh, Vector3(0.76, 0.56, 0.46), Color("#315f91"), Vector3(0, -0.12, 0))
	_ellipsoid(body_mesh, Vector3(0.47, 0.49, 0.43), Color("#f3c9a7"), Vector3(0, 0.73, -0.015))
	hair = Node3D.new()
	hair.position = Vector3(0, 0.97, -0.01)
	body_mesh.add_child(hair)
	_ellipsoid(hair, Vector3(0.5, 0.3, 0.48), Color("#26334a"), Vector3(0, 0.02, 0))
	_ellipsoid(hair, Vector3(0.18, 0.48, 0.22), Color("#26334a"), Vector3(-0.18, -0.18, 0.16))
	_ellipsoid(hair, Vector3(0.18, 0.48, 0.22), Color("#26334a"), Vector3(0.18, -0.18, 0.16))
	_ellipsoid(body_mesh, Vector3(0.48, 0.12, 0.48), Color("#d9b56d"), Vector3(0, -0.37, 0), 0.45)
	left_arm = Node3D.new()
	right_arm = Node3D.new()
	left_arm.position = Vector3(-0.43, 0.22, 0)
	right_arm.position = Vector3(0.43, 0.22, 0)
	body_mesh.add_child(left_arm)
	body_mesh.add_child(right_arm)
	_ellipsoid(left_arm, Vector3(0.22, 0.65, 0.24), Color("#e8e3da"), Vector3(0, -0.2, 0))
	_ellipsoid(right_arm, Vector3(0.22, 0.65, 0.24), Color("#e8e3da"), Vector3(0, -0.2, 0))
	left_leg = Node3D.new()
	right_leg = Node3D.new()
	left_leg.position = Vector3(-0.19, -0.5, 0)
	right_leg.position = Vector3(0.19, -0.5, 0)
	body_mesh.add_child(left_leg)
	body_mesh.add_child(right_leg)
	for leg in [left_leg, right_leg]:
		_ellipsoid(leg, Vector3(0.23, 0.72, 0.25), Color("#273a55"), Vector3(0, -0.2, 0))
		_ellipsoid(leg, Vector3(0.25, 0.16, 0.36), Color("#d8b98d"), Vector3(0, -0.57, -0.06))
	var sword := MeshInstance3D.new()
	var blade := BoxMesh.new()
	blade.size = Vector3(0.055, 0.82, 0.09)
	sword.mesh = blade
	sword.position = Vector3(0.34, -0.1, -0.22)
	sword.rotation.z = -0.18
	sword.material_override = _mat(Color("#ccefff"), 0.2, 0.65)
	right_arm.add_child(sword)

func _physics_process(delta: float) -> void:
	anim_clock += delta
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	var input_dir := move_input
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D): input_dir.x += 1.0
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S): input_dir.y += 1.0
	input_dir = input_dir.limit_length(1.0)
	var forward := Vector3(sin(camera_yaw), 0, cos(camera_yaw))
	var right := Vector3(forward.z, 0, -forward.x)
	var dir := (right * input_dir.x - forward * input_dir.y).normalized()
	var speed := sprint_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
	if flying:
		var target := dir * fly_speed
		velocity.x = move_toward(velocity.x, target.x, acceleration * delta)
		velocity.z = move_toward(velocity.z, target.z, acceleration * delta)
		velocity.y = move_toward(velocity.y, fly_vertical * fly_speed, acceleration * delta)
	else:
		var control := 1.0 if is_on_floor() else air_control
		var target := dir * speed
		velocity.x = move_toward(velocity.x, target.x, acceleration * control * delta)
		velocity.z = move_toward(velocity.z, target.z, acceleration * control * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity
	if dash_requested:
		if dash_cooldown <= 0.0:
			var dash_dir := dir if dir.length() > 0.1 else -global_transform.basis.z
			velocity.x = dash_dir.x * 18.0
			velocity.z = dash_dir.z * 18.0
			dash_cooldown = 1.1
		dash_requested = false
	move_and_slide()
	if dir.length() > 0.08:
		rotation.y = lerp_angle(rotation.y, atan2(dir.x, -dir.z), delta * 12.0)
	var moving := Vector2(velocity.x, velocity.z).length() > 0.6
	var gait := 13.0 if speed > walk_speed else 10.5
	var swing := sin(anim_clock * gait) * (0.5 if moving else 0.0)
	left_leg.rotation.x = swing
	right_leg.rotation.x = -swing
	left_arm.rotation.x = -swing * 0.72
	right_arm.rotation.x = swing * 0.72
	body_mesh.position.y = 0.92 + (absf(sin(anim_clock * gait)) * 0.045 if moving else 0.0)
	body_mesh.rotation.z = lerpf(body_mesh.rotation.z, -input_dir.x * 0.08, delta * 7.0)
