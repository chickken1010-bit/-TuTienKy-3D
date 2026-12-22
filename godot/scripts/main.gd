extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
var player: CharacterBody3D
var cam_pivot: Node3D
var camera: Camera3D
var joy := Vector2.ZERO
var touch_map := {}
var camera_touch := -1
var last_camera_touch := Vector2.ZERO
var zoom := 8.0
var flying := false
var ui: CanvasLayer

func _ready() -> void:
	_setup_environment()
	_build_world()
	_build_player()
	_build_camera()
	_build_ui()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#28618b")
	sky_mat.sky_horizon_color = Color("#f6bd91")
	sky_mat.ground_bottom_color = Color("#253d4b")
	sky_mat.ground_horizon_color = Color("#b9a78f")
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9dc9df")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color("#b4c9d4")
	env.fog_density = 0.008
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("#ffe2bd")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _surface_mesh(vertices: PackedVector3Array, indices: PackedInt32Array, colors: PackedColorArray = PackedColorArray()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	if colors.size() == vertices.size():
		arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _build_world() -> void:
	# A tessellated, softly rolling terrain mesh, not a flat primitive plane.
	var verts := PackedVector3Array()
	var inds := PackedInt32Array()
	var cols := PackedColorArray()
	var n := 72
	var span := 120.0
	for z in range(n + 1):
		for x in range(n + 1):
			var px := (float(x) / n - 0.5) * span
			var pz := (float(z) / n - 0.5) * span
			var h := sin(px * 0.11) * 0.55 + cos(pz * 0.09) * 0.42 + sin((px + pz) * 0.055) * 0.35
			verts.append(Vector3(px, h, pz))
			var shade := 0.82 + 0.12 * sin(px * 0.18) * cos(pz * 0.16)
			cols.append(Color(0.19 * shade, 0.43 * shade, 0.25 * shade))
	for z in range(n):
		for x in range(n):
			var a := z * (n + 1) + x
			var b := a + 1
			var c := a + n + 1
			var d := c + 1
			inds.append_array(PackedInt32Array([a, c, b, b, c, d]))
	var terrain := MeshInstance3D.new()
	terrain.mesh = _surface_mesh(verts, inds, cols)
	var terrain_mat := StandardMaterial3D.new()
	terrain_mat.vertex_color_use_as_albedo = true
	terrain_mat.roughness = 1.0
	terrain.material_override = terrain_mat
	terrain.create_trimesh_collision()
	add_child(terrain)

	# Layered distant mountain ridges use hand-shaped mesh silhouettes.
	for i in range(11):
		var ridge := _ridge_mesh(18.0 + float(i % 3) * 5.0, 22.0 + float(i % 4) * 3.0)
		var mountain := MeshInstance3D.new()
		mountain.mesh = ridge
		mountain.position = Vector3(-62 + i * 12, -1.0, -58 - (i % 3) * 7)
		var m := StandardMaterial3D.new()
		m.albedo_color = [Color("#557c91"), Color("#668c9b"), Color("#829eaa")][i % 3]
		m.roughness = 1.0
		mountain.material_override = m
		add_child(mountain)

	# Bamboo grove: curved tapered stems and hand-shaped leaf ribbons.
	for i in range(34):
		var x := randf_range(-28, 28)
		var z := randf_range(-28, 22)
		if Vector2(x, z).length() < 7.0:
			continue
		_add_bamboo(Vector3(x, 0, z), randf_range(4.0, 6.5))
	_add_pavilion(Vector3(0, 0, -19))
	_add_bridge()
	_add_waterfall_and_pond()
	_add_lantern(Vector3(-7, 0, -8))
	_add_lantern(Vector3(7, 0, -8))
	_add_floating_spirit_particles()

func _ridge_mesh(width: float, height: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var steps := 24
	for i in range(steps + 1):
		var x := -width * 0.5 + width * float(i) / steps
		var peak := sin(float(i) * 2.13) * 0.18 + cos(float(i) * 0.71) * 0.12
		v.append(Vector3(x, 0, -3))
		v.append(Vector3(x, height * (0.48 + peak), 0))
		v.append(Vector3(x, 0, 3))
	for i in range(steps):
		var a := i * 3
		ix.append_array(PackedInt32Array([a, a + 1, a + 3, a + 1, a + 4, a + 3, a + 1, a + 2, a + 4, a + 2, a + 5, a + 4]))
	return _surface_mesh(v, ix)

func _tube_mesh(points: PackedVector3Array, radius: float, sides: int = 7) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for p in range(points.size()):
		for s in range(sides):
			var a := TAU * float(s) / sides
			v.append(points[p] + Vector3(cos(a) * radius, 0, sin(a) * radius))
	for p in range(points.size() - 1):
		for s in range(sides):
			var a := p * sides + s
			var b := p * sides + (s + 1) % sides
			ix.append_array(PackedInt32Array([a, b, a + sides, b, b + sides, a + sides]))
	return _surface_mesh(v, ix)

func _add_bamboo(origin: Vector3, height: float) -> void:
	var stem_points := PackedVector3Array()
	for j in range(9):
		var t := float(j) / 8.0
		stem_points.append(Vector3(sin(t * 1.5) * 0.16, height * t, 0))
	var stem := MeshInstance3D.new()
	stem.mesh = _tube_mesh(stem_points, 0.075, 8)
	stem.position = origin
	var green := StandardMaterial3D.new()
	green.albedo_color = Color("#6a9b59")
	green.roughness = 0.75
	stem.material_override = green
	add_child(stem)
	for j in range(5):
		var y := height * (0.42 + j * 0.105)
		var side := -1.0 if j % 2 == 0 else 1.0
		var leaf_mesh := _leaf_mesh(1.25, 0.28)
		var leaf := MeshInstance3D.new()
		leaf.mesh = leaf_mesh
		leaf.position = origin + Vector3(side * 0.38, y, 0)
		leaf.rotation.z = side * -0.55
		var lm := StandardMaterial3D.new()
		lm.albedo_color = Color("#3e8751")
		lm.cull_mode = BaseMaterial3D.CULL_DISABLED
		leaf.material_override = lm
		add_child(leaf)

func _leaf_mesh(length: float, width: float) -> ArrayMesh:
	var v := PackedVector3Array([Vector3(0,0,0), Vector3(length*0.5,width,0.03), Vector3(length,0,0), Vector3(length*0.5,-width,0.03)])
	return _surface_mesh(v, PackedInt32Array([0,1,2,0,2,3]))

func _add_pavilion(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#70412f")
	var ivory := StandardMaterial3D.new()
	ivory.albedo_color = Color("#e6d2a7")
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("#a84337")
	for x in [-4.0, 4.0]:
		for z in [-3.0, 3.0]:
			var pillar := _lathe_mesh(PackedFloat32Array([0.24,0.21,0.19,0.22]), 4.6, 8)
			var p := MeshInstance3D.new()
			p.mesh = pillar
			p.position = Vector3(x, 2.3, z)
			p.material_override = red
			root.add_child(p)
	var platform := MeshInstance3D.new()
	platform.mesh = _lathe_mesh(PackedFloat32Array([5.7,5.9,5.8]), 0.48, 12)
	platform.position.y = 0.25
	platform.material_override = ivory
	root.add_child(platform)
	# Swept curved roof bands form an East Asian upturned eave profile.
	for layer in range(2):
		var roof := MeshInstance3D.new()
		roof.mesh = _curved_roof(6.2 - layer * 1.1, 4.7 - layer * 0.8, 0.8)
		roof.position.y = 5.1 + layer * 1.1
		roof.material_override = wood
		root.add_child(roof)
	var ridge := MeshInstance3D.new()
	ridge.mesh = _tube_mesh(PackedVector3Array([Vector3(-5,6.9,0),Vector3(-2.5,7.2,0),Vector3(0,7.25,0),Vector3(2.5,7.2,0),Vector3(5,6.9,0)]),0.18,8)
	ridge.material_override = ivory
	root.add_child(ridge)

func _lathe_mesh(profile: PackedFloat32Array, height: float, sides: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in range(profile.size()):
		for s in range(sides):
			var a := TAU * float(s) / sides
			v.append(Vector3(cos(a)*profile[j], height*float(j)/maxf(1,profile.size()-1), sin(a)*profile[j]))
	for j in range(profile.size()-1):
		for s in range(sides):
			var a := j*sides+s
			var b := j*sides+(s+1)%sides
			ix.append_array(PackedInt32Array([a,b,a+sides,b,b+sides,a+sides]))
	return _surface_mesh(v,ix)

func _curved_roof(w: float, d: float, rise: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	var steps := 18
	for i in range(steps+1):
		var t := float(i)/steps
		var x := lerpf(-w/2,w/2,t)
		var y := rise * pow(abs(t-0.5)*2.0,2.0)
		v.append(Vector3(x,y,-d/2))
		v.append(Vector3(x,y+0.25,-d/2+0.3))
		v.append(Vector3(x,y+0.25,d/2-0.3))
		v.append(Vector3(x,y,d/2))
	for i in range(steps):
		var a := i*4
		for j in range(3):
			ix.append_array(PackedInt32Array([a+j,a+j+1,a+j+4,a+j+1,a+j+5,a+j+4]))
	return _surface_mesh(v,ix)

func _add_bridge() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#9b9b8c")
	for i in range(9):
		var t := float(i)/8.0
		var block := MeshInstance3D.new()
		block.mesh = _lathe_mesh(PackedFloat32Array([0.9,0.95,0.9]),0.35,6)
		block.position = Vector3(-9+t*18, 0.3+sin(t*PI)*0.85, 8)
		block.material_override = stone
		add_child(block)

func _add_waterfall_and_pond() -> void:
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color("#51b8d2")
	water_mat.metallic = 0.15
	water_mat.roughness = 0.18
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.albedo_color.a = 0.82
	var pond := MeshInstance3D.new()
	pond.mesh = _ellipsoid_mesh(Vector3(9,0.12,6),24,12)
	pond.position = Vector3(19,0.12,-12)
	pond.material_override = water_mat
	add_child(pond)
	var fall := MeshInstance3D.new()
	fall.mesh = _curtain_mesh(7,10)
	fall.position = Vector3(18,5,-19)
	fall.material_override = water_mat
	add_child(fall)

func _ellipsoid_mesh(scale: Vector3, rings: int, segments: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for r in range(rings+1):
		var lat := PI*float(r)/rings
		for s in range(segments):
			var lon := TAU*float(s)/segments
			v.append(Vector3(sin(lat)*cos(lon)*scale.x, cos(lat)*scale.y, sin(lat)*sin(lon)*scale.z))
	for r in range(rings):
		for s in range(segments):
			var a:=r*segments+s
			var b:=r*segments+(s+1)%segments
			ix.append_array(PackedInt32Array([a,a+segments,b,b,a+segments,b+segments]))
	return _surface_mesh(v,ix)

func _curtain_mesh(w: float,h: float) -> ArrayMesh:
	var v:=PackedVector3Array()
	var ix:=PackedInt32Array()
	for y in range(12):
		for x in range(12):
			var u:=float(x)/11.0
			var t:=float(y)/11.0
			v.append(Vector3((u-0.5)*w, -t*h, sin(u*24+t*12)*0.12))
	for y in range(11):
		for x in range(11):
			var a:=y*12+x
			ix.append_array(PackedInt32Array([a,a+1,a+12,a+1,a+13,a+12]))
	return _surface_mesh(v,ix)

func _add_lantern(pos: Vector3) -> void:
	var root:=Node3D.new()
	root.position=pos
	add_child(root)
	var post:=MeshInstance3D.new()
	post.mesh=_tube_mesh(PackedVector3Array([Vector3.ZERO,Vector3(0,2.3,0)]),0.08,8)
	root.add_child(post)
	var glow:=MeshInstance3D.new()
	glow.mesh=_ellipsoid_mesh(Vector3(0.38,0.55,0.38),12,10)
	glow.position.y=2.1
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#ffb85c")
	mat.emission_enabled=true
	mat.emission=Color("#ff7a28")
	mat.emission_energy_multiplier=1.2
	glow.material_override=mat
	root.add_child(glow)
	var light:=OmniLight3D.new()
	light.position.y=2.1
	light.light_color=Color("#ffad5b")
	light.light_energy=0.8
	light.omni_range=7
	root.add_child(light)

func _add_floating_spirit_particles() -> void:
	var particles:=GPUParticles3D.new()
	particles.amount=90
	particles.lifetime=7.0
	particles.position=Vector3(0,2,0)
	var process:=ParticleProcessMaterial.new()
	process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents=Vector3(22,4,22)
	process.direction=Vector3(0,1,0)
	process.spread=35
	process.initial_velocity_min=0.15
	process.initial_velocity_max=0.65
	process.gravity=Vector3(0,0.08,0)
	process.scale_min=0.035
	process.scale_max=0.09
	particles.process_material=process
	var draw:=SphereMesh.new()
	draw.radius=0.045
	draw.height=0.09
	var pm:=StandardMaterial3D.new()
	pm.albedo_color=Color("#a8f3df")
	pm.emission_enabled=true
	pm.emission=Color("#69f2d5")
	pm.emission_energy_multiplier=2.0
	draw.material=pm
	particles.draw_pass_1=draw
	add_child(particles)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "TranMoc"
	player.position = Vector3(0, 1.0, 8)
	player.set_script(PLAYER_SCRIPT)
	add_child(player)

func _build_camera() -> void:
	cam_pivot=Node3D.new()
	player.add_child(cam_pivot)
	camera=Camera3D.new()
	camera.current=true
	camera.fov=68
	cam_pivot.add_child(camera)
	camera.position=Vector3(0,3.2,zoom)
	camera.look_at(Vector3(0,1.3,0),Vector3.UP)

func _build_ui() -> void:
	ui=CanvasLayer.new()
	add_child(ui)
	var panel=PanelContainer.new()
	panel.position=Vector2(18,14)
	panel.custom_minimum_size=Vector2(220,92)
	ui.add_child(panel)
	var label=Label.new()
	label.text="TRẦN MỘC  ·  PHÀM NHÂN\nHP  100/100     LINH LỰC  100\nThanh Vân Sơn · Ngoại môn"
	panel.add_child(label)
	var quest=Label.new()
	quest.text="NHIỆM VỤ  ·  Thăm dò Thanh Vân Sơn"
	quest.position=Vector2(18,116)
	ui.add_child(quest)
	var joy_bg=ColorRect.new()
	joy_bg.color=Color(0.12,0.18,0.2,0.35)
	joy_bg.size=Vector2(142,142)
	joy_bg.position=Vector2(28, get_viewport().get_visible_rect().size.y-170)
	ui.add_child(joy_bg)
	var joy_label=Label.new()
	joy_label.text="◉"
	joy_label.add_theme_font_size_override("font_size",54)
	joy_label.position=Vector2(68, get_viewport().get_visible_rect().size.y-133)
	ui.add_child(joy_label)
	var buttons=[["ĐÁNH",Vector2(-250,-150)],["KIẾM KHÍ",Vector2(-175,-210)],["HỎA CẦU",Vector2(-95,-160)],["NGỰ KIẾM",Vector2(-90,-80)]]
	var screen=get_viewport().get_visible_rect().size
	for item in buttons:
		var b=Button.new()
		b.text=item[0]
		b.position=screen+item[1]
		b.size=Vector2(78,62)
		ui.add_child(b)
		if item[0]=="NGỰ KIẾM":
			b.pressed.connect(func(): flying=!flying)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x > get_viewport().get_visible_rect().size.x*0.42:
				if camera_touch == -1:
					camera_touch=event.index
					last_camera_touch=event.position
			else:
				touch_map[event.index]=event.position
		else:
			touch_map.erase(event.index)
			if event.index==camera_touch:
				camera_touch=-1
	elif event is InputEventScreenDrag:
		if event.index==camera_touch:
			cam_pivot.rotation.y-=event.relative.x*0.006
			cam_pivot.rotation.x=clampf(cam_pivot.rotation.x-event.relative.y*0.004,-0.45,0.35)
		elif touch_map.has(event.index):
			var delta=event.position-touch_map[event.index]
			joy=Vector2(clampf(delta.x/55.0,-1,1),clampf(delta.y/55.0,-1,1))
			touch_map[event.index]=event.position
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: zoom=maxf(4.5,zoom-0.6)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: zoom=minf(12.0,zoom+0.6)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		cam_pivot.rotation.y-=event.relative.x*0.006
		camera.position.z=zoom

func _process(_delta: float) -> void:
	if camera:
		camera.position.z=zoom
