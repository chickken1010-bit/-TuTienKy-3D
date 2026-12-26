extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
var player
var pivot: Node3D
var camera: Camera3D
var touch_roles := {}
var joy_id := -1
var cam_ids := []
var joy_center := Vector2(112, 0)
var joy_value := Vector2.ZERO
var yaw := 0.0
var pitch := -0.22
var zoom := 8.0
var hud: CanvasLayer
var status_label: Label
var action_rect := Rect2()
var touch_positions: Dictionary = {}
var last_pinch_distance := 0.0
var crystal_count := 0
var crystal_total := 5
var portal_node: Node3D
var quest_complete := false
var portal_used := false

func _ready() -> void:
	_setup_input()
	_build_sky()
	_build_islands()
	_build_player()
	_build_camera()
	_build_hud()

func _setup_input() -> void:
	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	InputMap.action_add_event("jump", ev)

func _build_sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#3476a8")
	sm.sky_horizon_color = Color("#f6c6a0")
	sm.ground_bottom_color = Color("#31536a")
	sm.ground_horizon_color = Color("#b7c7c4")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9d9ff")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color("#c6dce9")
	env.fog_density = 0.006
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_color = Color("#ffe2bd")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _mat(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _mesh_node(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	parent.add_child(n)
	return n

func _build_islands() -> void:
	_build_island(Vector3(0, 0, 0), 17.0, Color("#65a66d"), true)
	_build_island(Vector3(31, 7, -22), 9.0, Color("#80b67b"), false)
	_build_island(Vector3(-29, 12, -34), 8.0, Color("#78a9a0"), false)
	_build_island(Vector3(5, 22, -57), 11.0, Color("#8ab8a1"), false)
	_build_bridge(Vector3(0, 1, -14), Vector3(31, 8, -22))
	_build_bridge(Vector3(-4, 1, -12), Vector3(-29, 13, -34))
	_build_trees()
	_build_crystals()

func _build_island(center: Vector3, radius: float, grass: Color, main_island: bool) -> void:
	var top := CylinderMesh.new()
	top.top_radius = radius
	top.bottom_radius = radius * 0.82
	top.height = 1.6
	top.radial_segments = 48
	var top_node := _mesh_node(top, _mat(grass), center + Vector3(0, -0.8, 0))
	var collision := StaticBody3D.new()
	collision.position = center + Vector3(0, -0.8, 0)
	add_child(collision)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 1.8
	cs.shape = shape
	collision.add_child(cs)
	var rock := CylinderMesh.new()
	rock.top_radius = radius * 0.82
	rock.bottom_radius = 0.25
	rock.height = radius * 1.15
	rock.radial_segments = 32
	var rock_node := _mesh_node(rock, _mat(Color("#6c7e91")), center + Vector3(0, -radius * 0.72, 0))
	rock_node.rotation.z = 0.08
	for i in range(9):
		var b := SphereMesh.new()
		b.radius = randf_range(0.8, 2.0)
		b.height = b.radius * 1.4
		var p := Vector3(randf_range(-radius*0.72,radius*0.72), -radius*0.9-randf_range(0,4), randf_range(-radius*0.72,radius*0.72))
		_mesh_node(b, _mat(Color("#74899a")), center + p)
	if main_island:
		var arch := TorusMesh.new()
		arch.inner_radius = 2.0
		arch.outer_radius = 2.35
		var a := _mesh_node(arch, _mat(Color("#d8cba9")), center + Vector3(0, 2.8, -8))
		a.rotation.x = PI/2

func _build_tree(pos: Vector3, scale_factor: float) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12 * scale_factor
	trunk.bottom_radius = 0.22 * scale_factor
	trunk.height = 2.4 * scale_factor
	_mesh_node(trunk, _mat(Color("#79553e")), pos + Vector3(0, 1.2*scale_factor, 0))
	for i in range(3):
		var crown := SphereMesh.new()
		crown.radius = 0.9 * scale_factor
		crown.height = 1.35 * scale_factor
		var leaf := _mesh_node(crown, _mat([Color("#4f9a70"),Color("#6caf7d"),Color("#83bd83")][i]), pos + Vector3(randf_range(-0.35,0.35)*scale_factor,(2.2+i*0.42)*scale_factor,randf_range(-0.3,0.3)*scale_factor))
		leaf.scale = Vector3(1.1,1.0,0.9)

func _build_trees() -> void:
	for i in range(26):
		var p := Vector3(randf_range(-13,13), 0.1, randf_range(-13,13))
		if p.length() < 5.0: continue
		_build_tree(p, randf_range(0.8,1.35))
	for i in range(8):
		_build_tree(Vector3(randf_range(23,37),7.2,randf_range(-28,-16)),randf_range(0.8,1.2))

func _build_crystals() -> void:
	for i in range(crystal_total):
		var crystal_area := Area3D.new()
		crystal_area.position = Vector3(-10.0 + float(i) * 4.0, 1.25, -4.0 if i % 2 == 0 else 4.0)
		crystal_area.collision_layer = 0
		crystal_area.collision_mask = 1
		crystal_area.add_to_group("floating_crystals")
		var crystal_mesh := PrismMesh.new()
		crystal_mesh.size = Vector3(0.8, 1.8, 0.8)
		var crystal := MeshInstance3D.new()
		crystal.mesh = crystal_mesh
		var glow := _mat(Color("#71eaff"), 0.16)
		glow.emission_enabled = true
		glow.emission = Color("#2acfff")
		glow.emission_energy_multiplier = 1.6
		crystal.material_override = glow
		crystal_area.add_child(crystal)
		var aura := OmniLight3D.new()
		aura.light_color = Color("#62eaff")
		aura.light_energy = 0.65
		aura.omni_range = 4.0
		crystal_area.add_child(aura)
		var collision := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 1.35
		collision.shape = sphere
		crystal_area.add_child(collision)
		crystal_area.body_entered.connect(_on_crystal_body_entered.bind(crystal_area))
		add_child(crystal_area)
	_build_portal()

func _build_portal() -> void:
	portal_node = Node3D.new()
	portal_node.position = Vector3(0, 0.1, -13.5)
	add_child(portal_node)
	var ring := TorusMesh.new()
	ring.inner_radius = 1.8
	ring.outer_radius = 2.1
	var gate := MeshInstance3D.new()
	gate.mesh = ring
	gate.rotation.x = PI / 2.0
	gate.material_override = _mat(Color("#9e8cce"), 0.22)
	portal_node.add_child(gate)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#a98aff")
	lamp.light_energy = 1.3
	lamp.omni_range = 8.0
	portal_node.add_child(lamp)
	var trigger := Area3D.new()
	trigger.name = "PortalTrigger"
	trigger.collision_layer = 0
	trigger.collision_mask = 1
	var trigger_shape := CollisionShape3D.new()
	var trigger_sphere := SphereShape3D.new()
	trigger_sphere.radius = 2.6
	trigger_shape.shape = trigger_sphere
	trigger.add_child(trigger_shape)
	trigger.body_entered.connect(_on_portal_body_entered)
	portal_node.add_child(trigger)

func _on_portal_body_entered(body: Node3D) -> void:
	if body != player or not quest_complete or portal_used:
		return
	portal_used = true
	player.global_position = Vector3(31, 10, -22)
	player.velocity = Vector3.ZERO
	status_label.text = "Cổng đã mở! Bạn đã đến Đảo Bình Minh."

func _on_crystal_body_entered(body: Node3D, crystal: Area3D) -> void:
	if body != player or not is_instance_valid(crystal):
		return
	crystal_count += 1
	crystal.queue_free()
	if crystal_count >= crystal_total:
		quest_complete = true
		status_label.text = "Đã đủ tinh thể! Cổng dịch chuyển đã thức tỉnh."
	else:
		status_label.text = "Tinh thể ánh sao: %d/%d" % [crystal_count, crystal_total]

func _build_bridge(a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	var plank := BoxMesh.new()
	plank.size = Vector3(2.6,0.35,length)
	var bridge := _mesh_node(plank,_mat(Color("#9a8064")), (a+b)*0.5)
	bridge.look_at(b,Vector3.UP)
	var body := StaticBody3D.new()
	body.position = bridge.position
	body.rotation = bridge.rotation
	add_child(body)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = plank.size
	col.shape = box
	body.add_child(col)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Explorer"
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector3(0,2,4)
	add_child(player)

func _build_camera() -> void:
	pivot = Node3D.new()
	pivot.position = Vector3(0,1.4,0)
	player.add_child(pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0,2.5,zoom)
	camera.current = true
	pivot.add_child(camera)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var title := Label.new()
	title.text = "SKYBOUND  •  ĐẢO TRÊN MÂY"
	title.position = Vector2(28,22)
	title.add_theme_font_size_override("font_size",24)
	title.add_theme_color_override("font_color",Color("#fff2cf"))
	hud.add_child(title)
	status_label = Label.new()
	status_label.text = "Thu thập 5 tinh thể ánh sao để mở cổng"
	status_label.position = Vector2(30,58)
	status_label.add_theme_font_size_override("font_size",16)
	status_label.add_theme_color_override("font_color",Color("#dff5ff"))
	hud.add_child(status_label)
	var hint := Label.new()
	hint.text = "Kéo trái: di chuyển     Vuốt phải: xoay camera     SPACE: nhảy"
	hint.position = Vector2(28,92)
	hint.add_theme_font_size_override("font_size",14)
	hint.add_theme_color_override("font_color",Color("#e7f1ff"))
	hud.add_child(hint)
	var jump := Button.new()
	jump.text = "NHẢY"
	jump.position = Vector2(1080,580)
	jump.size = Vector2(150,88)
	jump.add_theme_font_size_override("font_size",22)
	jump.pressed.connect(func(): player.velocity.y = player.jump_velocity)
	hud.add_child(jump)
	var glide := Button.new()
	glide.text = "LƯỚT GIÓ"
	glide.position = Vector2(900,600)
	glide.size = Vector2(160,68)
	glide.add_theme_font_size_override("font_size",18)
	glide.button_down.connect(func(): player.flying = true)
	glide.button_up.connect(func():
		player.flying = false
		player.fly_vertical = 0.0)
	hud.add_child(glide)
	var up := Button.new()
	up.text = "BAY LÊN"
	up.position = Vector2(900, 510)
	up.size = Vector2(145, 62)
	up.button_down.connect(func():
		player.flying = true
		player.fly_vertical = 1.0)
	up.button_up.connect(func(): player.fly_vertical = 0.0)
	hud.add_child(up)
	var down := Button.new()
	down.text = "HẠ ĐỘ CAO"
	down.position = Vector2(900, 575)
	down.size = Vector2(145, 62)
	down.button_down.connect(func():
		player.flying = true
		player.fly_vertical = -1.0)
	down.button_up.connect(func(): player.fly_vertical = 0.0)
	hud.add_child(down)
	var dash := Button.new()
	dash.text = "LƯỚT NHANH"
	dash.position = Vector2(1060, 500)
	dash.size = Vector2(170, 62)
	dash.pressed.connect(func(): player.dash_requested = true)
	hud.add_child(dash)
	var stick := Panel.new()
	stick.position = Vector2(48,520)
	stick.size = Vector2(150,150)
	stick.modulate = Color(0.55,0.78,0.95,0.24)
	stick.add_theme_stylebox_override("panel",_panel_style(Color("#b5d9ed"),0.22))
	hud.add_child(stick)
	var dot := Label.new()
	dot.text = "●"
	dot.position = Vector2(99,564)
	dot.add_theme_font_size_override("font_size",50)
	dot.add_theme_color_override("font_color",Color("#e9f8ff"))
	dot.name = "JoystickDot"
	stick.add_child(dot)

func _panel_style(color: Color, alpha: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(color.r,color.g,color.b,alpha)
	s.border_color = Color(1,1,1,0.55)
	s.set_border_width_all(2)
	s.set_corner_radius_all(75)
	return s

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_positions[event.index] = event.position
			if event.position.x < get_viewport().get_visible_rect().size.x * 0.42 and joy_id == -1:
				joy_id = event.index
				joy_center = event.position
			elif event.position.x >= get_viewport().get_visible_rect().size.x * 0.42 and event.position.y < get_viewport().get_visible_rect().size.y * 0.68:
				cam_ids.append(event.index)
				if cam_ids.size() == 2:
					last_pinch_distance = _pinch_distance()
		else:
			touch_positions.erase(event.index)
			if event.index == joy_id:
				joy_id = -1
				joy_value = Vector2.ZERO
				player.move_input = Vector2.ZERO
			cam_ids.erase(event.index)
			if cam_ids.size() < 2:
				last_pinch_distance = 0.0
	elif event is InputEventScreenDrag:
		touch_positions[event.index] = event.position
		if event.index == joy_id:
			joy_value = ((event.position - joy_center) / 68.0).limit_length(1.0)
			player.move_input = joy_value
		elif event.index in cam_ids:
			if cam_ids.size() >= 2:
				var distance := _pinch_distance()
				if last_pinch_distance > 0.0:
					zoom = clampf(zoom - (distance - last_pinch_distance) * 0.025, 4.2, 13.0)
				last_pinch_distance = distance
			else:
				yaw -= event.relative.x * 0.006
				pitch = clampf(pitch - event.relative.y * 0.004, -0.55, 0.18)
				player.camera_yaw = yaw
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		yaw -= event.relative.x * 0.006
		pitch = clampf(pitch - event.relative.y * 0.004, -0.55, 0.18)
		player.camera_yaw = yaw

func _pinch_distance() -> float:
	if cam_ids.size() < 2:
		return 0.0
	var first: Vector2 = touch_positions.get(cam_ids[0], Vector2.ZERO)
	var second: Vector2 = touch_positions.get(cam_ids[1], Vector2.ZERO)
	return first.distance_to(second)

func _process(delta: float) -> void:
	if pivot and camera:
		pivot.rotation.y = lerp_angle(pivot.rotation.y,yaw,delta*12.0)
		pivot.rotation.x = lerp_angle(pivot.rotation.x,pitch,delta*10.0)
		camera.position = camera.position.lerp(Vector3(0, 2.5, zoom), delta * 5.0)
		var target: Vector3 = player.global_position + Vector3(0, 0.9, 0)
		var desired: Vector3 = pivot.to_global(camera.position)
		var query := PhysicsRayQueryParameters3D.create(target, desired)
		query.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			camera.global_position = hit.position + hit.normal * 0.28
		else:
			camera.global_position = desired
		camera.look_at(target, Vector3.UP)
		if portal_node:
			portal_node.rotate_y(delta * 0.18)
		for crystal in get_tree().get_nodes_in_group("floating_crystals"):
			crystal.rotate_y(delta * 0.8)
	if status_label:
		if not quest_complete:
			status_label.text = "Nhiệm vụ: thu thập tinh thể ánh sao  %d/%d" % [crystal_count, crystal_total]
