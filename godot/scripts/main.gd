extends Node3D

const CarScript = preload("res://scripts/car.gd")
var car: PlayerCar
var camera: Camera3D
var speed_label: Label
var touch_state := {}

func _ready() -> void:
	_setup_input()
	_build_environment()
	_build_track()
	car = CarScript.new()
	car.position = Vector3(0, 1.35, 3)
	add_child(car)
	_build_camera()
	_build_ui()

func _process(delta: float) -> void:
	if is_instance_valid(car) and is_instance_valid(camera):
		var target := car.global_position + Vector3(0, 5.8, 12.5)
		camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-4.2 * delta))
		camera.look_at(car.global_position + Vector3(0, 0.9, -5.0), Vector3.UP)
		if speed_label:
			var kmh := int(car.linear_velocity.length() * 3.6)
			speed_label.text = str(kmh) + " KM/H"

func _setup_input() -> void:
	var actions := ["accelerate", "reverse", "brake", "steer_left", "steer_right"]
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	var keys := {
		"accelerate": [KEY_W, KEY_UP, KEY_SPACE],
		"reverse": [KEY_S, KEY_DOWN],
		"steer_left": [KEY_A, KEY_LEFT],
		"steer_right": [KEY_D, KEY_RIGHT],
		"brake": [KEY_SHIFT]
	}
	for action in keys:
		for keycode in keys[action]:
			var event := InputEventKey.new()
			event.keycode = keycode
			InputMap.action_add_event(action, event)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.25, 0.42)
	sky_mat.sky_horizon_color = Color(0.62, 0.76, 0.86)
	sky_mat.ground_bottom_color = Color(0.12, 0.15, 0.12)
	sky_mat.ground_horizon_color = Color(0.45, 0.53, 0.48)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _build_track() -> void:
	# Wide rolling terrain with a raised road, banked sections and several launch ramps.
	_make_ground()
	_make_road()
	for z in [-42.0, -112.0, -205.0, -310.0]:
		_make_ramp(z)
	for z in range(-360, 40, 24):
		_make_roadside_details(float(z))
	for side in [-1.0, 1.0]:
		for i in range(18):
			var z := -float(i) * 22.0 - 8.0
			_make_tree(Vector3(side * (13.0 + fmod(float(i) * 3.7, 9.0)), 0, z))

func _road_height(z: float) -> float:
	var rolling := sin(z * 0.027) * 0.42 + sin(z * 0.011) * 0.72
	var ramp := 0.0
	for center in [-42.0, -112.0, -205.0, -310.0]:
		var d := absf(z - center)
		if d < 10.0:
			ramp = maxf(ramp, (1.0 - d / 10.0) * 2.4)
	return rolling + ramp

func _make_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size_x := 170.0
	var start_z := 45.0
	var end_z := -410.0
	var nx := 48
	var nz := 90
	for iz in range(nz):
		for ix in range(nx):
			var x0 := -size_x * 0.5 + size_x * float(ix) / nx
			var x1 := -size_x * 0.5 + size_x * float(ix + 1) / nx
			var z0 := start_z + (end_z - start_z) * float(iz) / nz
			var z1 := start_z + (end_z - start_z) * float(iz + 1) / nz
			var a := _terrain_point(x0, z0)
			var b := _terrain_point(x1, z0)
			var c := _terrain_point(x0, z1)
			var d := _terrain_point(x1, z1)
			st.set_smooth_group(-1)
			st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
			st.add_vertex(b); st.add_vertex(c); st.add_vertex(d)
	var mesh := st.commit()
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.material_override = _mat(Color(0.22, 0.31, 0.19), 0.0, 1.0)
	add_child(ground)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	add_child(body)

func _terrain_point(x: float, z: float) -> Vector3:
	var hill := sin(x * 0.085 + z * 0.012) * 2.8 + cos(z * 0.035 + x * 0.025) * 2.0
	var valley := -absf(x) * 0.025
	var y := hill + valley
	if absf(x) < 7.0:
		y = _road_height(z) - 0.18
	return Vector3(x, y - 0.65, z)

func _make_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 440
	for i in range(segments):
		var z0 := 45.0 - float(i)
		var z1 := z0 - 1.0
		var y0 := _road_height(z0)
		var y1 := _road_height(z1)
		var a := Vector3(-6.0, y0, z0)
		var b := Vector3(6.0, y0, z0)
		var c := Vector3(-6.0, y1, z1)
		var d := Vector3(6.0, y1, z1)
		st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
		st.add_vertex(b); st.add_vertex(c); st.add_vertex(d)
	var mesh := st.commit()
	var road := MeshInstance3D.new()
	road.mesh = mesh
	road.material_override = _mat(Color(0.12, 0.14, 0.16), 0.05, 0.92)
	add_child(road)
	var collider := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	collider.add_child(shape)
	add_child(collider)
	for x in [-6.25, 6.25]:
		var rail := _box_mesh(Vector3(0.25, 0.28, 440), Color(0.88, 0.53, 0.12))
		rail.position = Vector3(x, 0.28, -175)
		add_child(rail)
		var rail_body := StaticBody3D.new()
		var rail_shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.25, 0.28, 440)
		rail_shape.shape = box
		rail_body.position = rail.position
		rail_body.add_child(rail_shape)
		add_child(rail_body)

func _make_ramp(z: float) -> void:
	var ramp := _box_mesh(Vector3(9.0, 0.7, 11.0), Color(0.25, 0.29, 0.32))
	ramp.position = Vector3(0, _road_height(z) + 0.85, z)
	ramp.rotation.x = deg_to_rad(-13)
	add_child(ramp)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(9.0, 0.7, 11.0)
	shape.shape = box
	body.position = ramp.position
	body.rotation = ramp.rotation
	body.add_child(shape)
	add_child(body)
	for x in [-4.7, 4.7]:
		var stripe := _box_mesh(Vector3(0.16, 0.06, 10.5), Color(1.0, 0.65, 0.08))
		stripe.position = ramp.position + Vector3(x, 0.39, 0)
		stripe.rotation = ramp.rotation
		add_child(stripe)

func _make_roadside_details(z: float) -> void:
	for x in [-6.8, 6.8]:
		var post := _box_mesh(Vector3(0.12, 0.9, 0.12), Color(0.92, 0.9, 0.78))
		post.position = Vector3(x, _road_height(z) + 0.48, z)
		add_child(post)
		if int(absf(z)) % 48 == 0:
			var sign := _box_mesh(Vector3(0.7, 0.55, 0.1), Color(0.95, 0.62, 0.12))
			sign.position = post.position + Vector3(-x * 0.08, 1.0, 0)
			add_child(sign)

func _make_tree(pos: Vector3) -> void:
	var trunk := _box_mesh(Vector3(0.48, 3.0, 0.48), Color(0.25, 0.16, 0.09))
	trunk.position = pos + Vector3(0, 1.5, 0)
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.7
	sphere.height = 3.5
	crown.mesh = sphere
	crown.material_override = _mat(Color(0.12, 0.28, 0.15), 0, 0.95)
	crown.position = pos + Vector3(0, 3.7, 0)
	add_child(crown)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70.0
	camera.position = Vector3(0, 8, 17)
	add_child(camera)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var panel := ColorRect.new()
	panel.color = Color(0.015, 0.025, 0.04, 0.62)
	panel.position = Vector2(18, 18)
	panel.size = Vector2(190, 62)
	root.add_child(panel)
	speed_label = Label.new()
	speed_label.position = Vector2(32, 25)
	speed_label.add_theme_font_size_override("font_size", 27)
	speed_label.add_theme_color_override("font_color", Color.WHITE)
	speed_label.text = "0 KM/H"
	panel.add_child(speed_label)
	_add_touch_button(root, "◀", Vector2(24, -170), "steer_left", false)
	_add_touch_button(layer, "▶", Vector2(128, -170), "steer_right", false)
	_add_touch_button(layer, "BRAKE", Vector2(-210, -170), "brake", true)
	_add_touch_button(layer, "GAS", Vector2(-105, -170), "accelerate", true)

func _add_touch_button(parent: Control, title: String, offset: Vector2, action: String, right_side: bool) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(88, 82)
	button.anchor_left = 0.0 if not right_side else 1.0
	button.anchor_right = 0.0 if not right_side else 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.position = offset
	button.add_theme_font_size_override("font_size", 23)
	button.modulate = Color(1, 1, 1, 0.82)
	parent.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))

func _box_mesh(size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = _mat(color, 0.05, 0.85)
	return node

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
