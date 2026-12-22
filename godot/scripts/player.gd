extends CharacterBody3D

var speed := 5.2
var jump_velocity := 6.5
var gravity := 18.0
var yaw_target := 0.0
var flying := false
var rig: Skeleton3D
var visual: Node3D
var anim_time := 0.0
var limb_nodes: Array[Node3D] = []

func _ready() -> void:
	_build_rig_visual()

func _make_surface_ellipsoid(scale: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 20
	mesh.rings = 12
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.scale = scale
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	node.material_override = mat
	return node

func _build_rig_visual() -> void:
	visual=Node3D.new()
	add_child(visual)
	rig=Skeleton3D.new()
	rig.name="HumanoidRig"
	visual.add_child(rig)
	var root_bone=rig.get_bone_count()
	rig.add_bone("Root")
	rig.add_bone("Spine")
	rig.set_bone_parent(1,0)
	rig.add_bone("Head")
	rig.set_bone_parent(2,1)
	rig.add_bone("Arm_L")
	rig.set_bone_parent(3,1)
	rig.add_bone("Arm_R")
	rig.set_bone_parent(4,1)
	rig.add_bone("Leg_L")
	rig.set_bone_parent(5,0)
	rig.add_bone("Leg_R")
	rig.set_bone_parent(6,0)
	rig.set_bone_rest(0,Transform3D(Basis.IDENTITY,Vector3(0,0,0)))
	rig.set_bone_rest(1,Transform3D(Basis.IDENTITY,Vector3(0,1.0,0)))
	rig.set_bone_rest(2,Transform3D(Basis.IDENTITY,Vector3(0,0.92,0)))
	rig.set_bone_rest(3,Transform3D(Basis.IDENTITY,Vector3(-0.43,0.35,0)))
	rig.set_bone_rest(4,Transform3D(Basis.IDENTITY,Vector3(0.43,0.35,0)))
	rig.set_bone_rest(5,Transform3D(Basis.IDENTITY,Vector3(-0.2,-0.45,0)))
	rig.set_bone_rest(6,Transform3D(Basis.IDENTITY,Vector3(0.2,-0.45,0)))
	# Distinct fitted body meshes are attached to the articulated skeleton.
	var robe_mat=Color("#d6e5ed")
	var sash_mat=Color("#a63f42")
	var torso=_make_surface_ellipsoid(Vector3(0.48,0.72,0.31),robe_mat)
	torso.position=Vector3(0,1.18,0)
	visual.add_child(torso)
	var coat=_make_surface_ellipsoid(Vector3(0.56,0.56,0.34),Color("#294e77"))
	coat.position=Vector3(0,0.92,0)
	visual.add_child(coat)
	var head=_make_surface_ellipsoid(Vector3(0.29,0.36,0.29),Color("#f2c9aa"))
	head.position=Vector3(0,2.12,0)
	visual.add_child(head)
	var hair=_make_surface_ellipsoid(Vector3(0.33,0.31,0.32),Color("#202c40"))
	hair.position=Vector3(0,2.35,-0.04)
	visual.add_child(hair)
	var sash=_make_surface_ellipsoid(Vector3(0.49,0.10,0.33),sash_mat)
	sash.position=Vector3(0,1.47,0)
	visual.add_child(sash)
	for side in [-1.0,1.0]:
		var arm=_make_surface_ellipsoid(Vector3(0.16,0.48,0.17),Color("#dce7ee"))
		arm.position=Vector3(side*0.53,1.15,0)
		arm.rotation.z=side*-0.18
		visual.add_child(arm)
		var leg=_make_surface_ellipsoid(Vector3(0.19,0.49,0.22),Color("#26394f"))
		leg.position=Vector3(side*0.21,0.42,0)
		visual.add_child(leg)
		var boot=_make_surface_ellipsoid(Vector3(0.2,0.13,0.3),Color("#59453c"))
		boot.position=Vector3(side*0.21,0.12,-0.06)
		visual.add_child(boot)
		limb_nodes.append(arm)
		limb_nodes.append(leg)
	# A slender curved scabbard/sword silhouette, not a default primitive.
	var blade=_make_surface_ellipsoid(Vector3(0.045,0.72,0.055),Color("#c8e9f4"))
	blade.position=Vector3(0.66,1.25,0)
	blade.rotation.z=-0.25
	visual.add_child(blade)
	var guard=_make_surface_ellipsoid(Vector3(0.2,0.045,0.07),Color("#d8b56b"))
	guard.position=Vector3(0.66,0.58,0)
	visual.add_child(guard)

func _physics_process(delta: float) -> void:
	anim_time+=delta
	var input_vec=Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): input_vec.x-=1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): input_vec.x+=1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): input_vec.y-=1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): input_vec.y+=1
	var parent=get_parent()
	if parent and "joy" in parent:
		input_vec+=parent.joy
	input_vec=input_vec.limit_length(1.0)
	var direction=Vector3(input_vec.x,0,input_vec.y)
	direction=direction.rotated(Vector3.UP,rotation.y)
	if direction.length()>0.08:
		yaw_target=atan2(direction.x,direction.z)
		rotation.y=lerp_angle(rotation.y,yaw_target,delta*10.0)
		velocity.x=direction.x*speed
		velocity.z=direction.z*speed
	else:
		velocity.x=move_toward(velocity.x,0,18*delta)
		velocity.z=move_toward(velocity.z,0,18*delta)
	if flying:
		velocity.y=0
		position.y=lerp(position.y,2.2,delta*3.0)
	elif not is_on_floor():
		velocity.y-=gravity*delta
	else:
		if Input.is_key_just_pressed(KEY_SPACE): velocity.y=jump_velocity
	move_and_slide()
	var moving=Vector2(velocity.x,velocity.z).length()>0.5
	for i in range(limb_nodes.size()):
		var target=sin(anim_time*9.0+(PI if i%2==0 else 0.0))*0.38 if moving else 0.0
		if i%2==0:
			limb_nodes[i].rotation.z=lerp_angle(limb_nodes[i].rotation.z,target,delta*9.0)
		else:
			limb_nodes[i].rotation.x=lerp_angle(limb_nodes[i].rotation.x,target,delta*9.0)
