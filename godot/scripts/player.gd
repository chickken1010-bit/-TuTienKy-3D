extends CharacterBody3D

var speed := 5.2
var jump_velocity := 6.5
var gravity := 18.0
var flying := false
var rig: Skeleton3D
var anim_time := 0.0
var limb_bones := [3, 4, 5, 6]

func _ready() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.85
	collider.shape = capsule
	collider.position.y = 0.93
	add_child(collider)
	_build_rig_visual()

func _ellipsoid_mesh(scale: Vector3, color: Color) -> MeshInstance3D:
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var rings := 12
	var segments := 18
	for r in range(rings + 1):
		var lat := PI * float(r) / rings
		for s in range(segments):
			var lon := TAU * float(s) / segments
			vertices.append(Vector3(sin(lat) * cos(lon) * scale.x, cos(lat) * scale.y, sin(lat) * sin(lon) * scale.z))
	for r in range(rings):
		for s in range(segments):
			var a := r * segments + s
			var b := r * segments + (s + 1) % segments
			indices.append_array(PackedInt32Array([a, a + segments, b, b, a + segments, b + segments]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.78
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = mat
	return node

func _bone_attachment(bone_name: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone_name
	rig.add_child(attachment)
	return attachment

func _build_rig_visual() -> void:
	rig = Skeleton3D.new()
	rig.name = "TranMoc_Humanoid_Skeleton"
	add_child(rig)
	rig.add_bone("Root")
	rig.add_bone("Spine")
	rig.set_bone_parent(1, 0)
	rig.add_bone("Head")
	rig.set_bone_parent(2, 1)
	rig.add_bone("Arm_L")
	rig.set_bone_parent(3, 1)
	rig.add_bone("Arm_R")
	rig.set_bone_parent(4, 1)
	rig.add_bone("Leg_L")
	rig.set_bone_parent(5, 0)
	rig.add_bone("Leg_R")
	rig.set_bone_parent(6, 0)
	rig.set_bone_rest(0, Transform3D(Basis.IDENTITY, Vector3.ZERO))
	rig.set_bone_rest(1, Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)))
	rig.set_bone_rest(2, Transform3D(Basis.IDENTITY, Vector3(0, 0.92, 0)))
	rig.set_bone_rest(3, Transform3D(Basis.IDENTITY, Vector3(-0.43, 0.35, 0)))
	rig.set_bone_rest(4, Transform3D(Basis.IDENTITY, Vector3(0.43, 0.35, 0)))
	rig.set_bone_rest(5, Transform3D(Basis.IDENTITY, Vector3(-0.2, -0.45, 0)))
	rig.set_bone_rest(6, Transform3D(Basis.IDENTITY, Vector3(0.2, -0.45, 0)))
	var spine := _bone_attachment("Spine")
	var torso := _ellipsoid_mesh(Vector3(0.48, 0.72, 0.31), Color("#d6e5ed"))
	torso.position = Vector3(0, 0.18, 0)
	spine.add_child(torso)
	var coat := _ellipsoid_mesh(Vector3(0.56, 0.56, 0.34), Color("#294e77"))
	coat.position = Vector3(0, -0.08, 0)
	spine.add_child(coat)
	var sash := _ellipsoid_mesh(Vector3(0.49, 0.10, 0.33), Color("#a63f42"))
	sash.position = Vector3(0, 0.47, 0)
	spine.add_child(sash)
	var head_attachment := _bone_attachment("Head")
	head_attachment.add_child(_ellipsoid_mesh(Vector3(0.29, 0.36, 0.29), Color("#f2c9aa")))
	var hair := _ellipsoid_mesh(Vector3(0.33, 0.31, 0.32), Color("#202c40"))
	hair.position = Vector3(0, 0.18, -0.04)
	head_attachment.add_child(hair)
	for side in [-1.0, 1.0]:
		var arm_name := "Arm_L" if side < 0 else "Arm_R"
		var arm_attach := _bone_attachment(arm_name)
		var arm := _ellipsoid_mesh(Vector3(0.16, 0.48, 0.17), Color("#dce7ee"))
		arm.position.y = -0.24
		arm_attach.add_child(arm)
		var leg_name := "Leg_L" if side < 0 else "Leg_R"
		var leg_attach := _bone_attachment(leg_name)
		var leg := _ellipsoid_mesh(Vector3(0.19, 0.49, 0.22), Color("#26394f"))
		leg.position.y = -0.24
		leg_attach.add_child(leg)
		var boot := _ellipsoid_mesh(Vector3(0.2, 0.13, 0.3), Color("#59453c"))
		boot.position = Vector3(0, -0.58, -0.06)
		leg_attach.add_child(boot)
	var blade := _ellipsoid_mesh(Vector3(0.045, 0.72, 0.055), Color("#c8e9f4"))
	blade.position = Vector3(0.67, 1.22, 0)
	blade.rotation.z = -0.25
	add_child(blade)

func _physics_process(delta: float) -> void:
	anim_time += delta
	var input_vec := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_vec.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_vec.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_vec.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_vec.y += 1
	var parent_node := get_parent()
	if parent_node:
		var touch_input = parent_node.get("joy")
		if touch_input is Vector2:
			input_vec += touch_input
	input_vec = input_vec.limit_length(1.0)
	var direction := Vector3(input_vec.x, 0, input_vec.y)
	if direction.length() > 0.05:
		direction = direction.rotated(Vector3.UP, rotation.y)
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), delta * 10.0)
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, 18 * delta)
		velocity.z = move_toward(velocity.z, 0, 18 * delta)
	if flying:
		velocity.y = 0
		position.y = lerp(position.y, 2.2, delta * 3.0)
	elif not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_key_just_pressed(KEY_SPACE):
		velocity.y = jump_velocity
	move_and_slide()
	var moving := Vector2(velocity.x, velocity.z).length() > 0.5
	for i in range(4):
		var angle := sin(anim_time * 9.0 + (PI if i % 2 == 0 else 0.0)) * 0.42 if moving else 0.0
		rig.set_bone_pose_rotation(limb_bones[i], Quaternion(Vector3.RIGHT if i < 2 else Vector3.FORWARD, angle))
