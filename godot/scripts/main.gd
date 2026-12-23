extends Node3D

const CarScript = preload("res://scripts/car.gd")
const SAVE_PATH = "user://car_evolve.cfg"
const TRACK_WIDTH := 10.0
const SEGMENT_LENGTH := 180.0

var car: Node3D
var camera: Camera3D
var road_segments: Array[Node3D] = []
var coins: Array[Node3D] = []
var obstacles: Array[Node3D] = []
var distance := 0.0
var run_coins := 0
var total_coins := 0
var speed := 18.0
var steer := 0.0
var lane_x := 0.0
var jump_height := 0.0
var jump_velocity := 0.0
var crashed := false
var garage_open := false
var engine_level := 0
var income_level := 0
var turbo_level := 0
var coin_multiplier := 1
var best_distance := 0.0
var distance_label: Label
var coin_label: Label
var speed_label: Label
var message_label: Label
var garage_panel: Panel
var left_pressed := false
var right_pressed := false
var touch_start := Vector2.ZERO
var road_mat: ShaderMaterial
var stripe_mat: StandardMaterial3D
var grass_mat: StandardMaterial3D
var coin_mat: StandardMaterial3D
var obstacle_mat: StandardMaterial3D

func _ready() -> void:
	_load_save()
	_make_materials()
	_build_environment()
	_build_world()
	car = CarScript.new()
	add_child(car)
	car.position = Vector3(0, 0.2, 0)
	car.apply_upgrade(engine_level + turbo_level)
	_build_camera()
	_build_ui()
	_spawn_course()
	_update_hud()

func _process(delta: float) -> void:
	if garage_open:
		return
	if not crashed:
		var target_speed := 18.0 + float(engine_level) * 1.8
		speed = move_toward(speed, target_speed, delta * 2.5)
		distance += speed * delta
		car.position.z = -distance
		var steer_input := Input.get_axis("ui_left", "ui_right")
		if left_pressed: steer_input -= 1.0
		if right_pressed: steer_input += 1.0
		lane_x = clampf(lane_x + steer_input * delta * (8.5 + float(engine_level) * 0.15), -4.15, 4.15)
		car.position.x = lerpf(car.position.x, lane_x, 1.0 - exp(-12.0 * delta))
		car.rotation.z = lerpf(car.rotation.z, -steer_input * 0.16, 1.0 - exp(-8.0 * delta))
		if absf(steer_input) < 0.05:
			car.rotation.z = lerpf(car.rotation.z, 0.0, delta * 4.0)
		jump_velocity -= 19.0 * delta
		jump_height = maxf(0.0, jump_height + jump_velocity * delta)
		if jump_height <= 0.0: jump_velocity = 0.0
		car.position.y = 0.2 + jump_height
		_check_pickups_and_hits()
		if car.position.x < -5.0 or car.position.x > 5.0:
			_crash()
		if int(distance) > best_distance:
			best_distance = distance
	_update_camera(delta)
	_animate_pickups(delta)
	if distance > 420.0:
		_recycle_course()
	_update_hud()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_start = event.position
		else:
			var dx: float = event.position.x - touch_start.x
			if absf(dx) > 30.0 and not garage_open and not crashed:
				lane_x = clampf(lane_x + signf(dx) * 2.0, -4.0, 4.0)
	elif event is InputEventScreenDrag and not garage_open and not crashed:
		lane_x = clampf(lane_x + event.relative.x * 0.012, -4.15, 4.15)

func _make_materials() -> void:
	road_mat = ShaderMaterial.new()
	road_mat.shader = preload("res://shaders/road_reflections.gdshader")
	road_mat.set_shader_parameter("asphalt_color", Color(0.045, 0.065, 0.10, 1.0))
	road_mat.set_shader_parameter("sheen_color", Color(0.18, 0.48, 0.78, 1.0))
	stripe_mat = _mat(Color(1.0, 0.88, 0.48))
	grass_mat = _mat(Color(0.24, 0.68, 0.38))
	coin_mat = _mat(Color(1.0, 0.72, 0.08), 0.65, 0.25)
	obstacle_mat = _mat(Color(0.94, 0.22, 0.18))

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.48, 0.82)
	sky_mat.sky_horizon_color = Color(0.72, 0.88, 0.98)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.88, 1.0)
	env.ambient_light_energy = 1.0
	env.ambient_light_color = Color(0.72, 0.82, 1.0)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.65
	sun.light_color = Color(1.0, 0.91, 0.78)
	sun.shadow_enabled = true
	add_child(sun)

func _build_world() -> void:
	var ground := _box(Vector3(90, 0.5, 10000), grass_mat)
	add_child(ground)
	ground.position = Vector3(0, -0.55, -4880)
	var left_wall := _box(Vector3(0.35, 0.7, 10000), _mat(Color(1.0, 0.48, 0.16)))
	add_child(left_wall)
	left_wall.position = Vector3(-5.3, 0.15, -4880)
	var right_wall := _box(Vector3(0.35, 0.7, 10000), _mat(Color(1.0, 0.48, 0.16)))
	add_child(right_wall)
	right_wall.position = Vector3(5.3, 0.15, -4880)

func _spawn_course() -> void:
	if road_segments.is_empty():
		for i in range(6):
			var z := -float(i) * SEGMENT_LENGTH
			_make_road_segment(z)
	for i in range(90):
		var z := -12.0 - float(i) * 6.0
		if i % 7 == 0:
			_make_ramp(z)
		elif i % 3 == 0:
			_make_obstacle(z, [-3.1, 0.0, 3.1][i % 3])
		else:
			_make_coin_line(z, [-3.1, 0.0, 3.1][i % 3], 4 if i % 4 == 0 else 3)

func _make_road_segment(z: float) -> void:
	var root := Node3D.new()
	root.position.z = z
	add_child(root)
	var road := _box(Vector3(10.0, 0.28, SEGMENT_LENGTH), road_mat)
	road.position.y = -0.14
	root.add_child(road)
	for x in [-1.65, 1.65]:
		for j in range(15):
			var dash := _box(Vector3(0.10, 0.025, 4.2), stripe_mat)
			dash.position = Vector3(x, 0.012, -SEGMENT_LENGTH * 0.5 + float(j) * 12.0 + 5.0)
			root.add_child(dash)
	for side in [-1.0, 1.0]:
		for j in range(9):
			var tree := _make_tree()
			tree.position = Vector3(side * (8.0 + float(j % 3) * 2.5), 0, -float(j) * 21.0 - 8.0)
			root.add_child(tree)
	road_segments.append(root)

func _make_tree() -> Node3D:
	var root := Node3D.new()
	var trunk := _box(Vector3(0.35, 1.7, 0.35), _mat(Color(0.42, 0.23, 0.12)))
	trunk.position.y = 0.85
	root.add_child(trunk)
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.35
	sphere.height = 2.7
	crown.mesh = sphere
	crown.material_override = _mat([Color(0.12,0.55,0.28),Color(0.2,0.65,0.32),Color(0.34,0.72,0.3)][randi_range(0,2)])
	crown.position.y = 2.55
	root.add_child(crown)
	return root

func _make_coin_line(z: float, x: float, count: int) -> void:
	for i in range(count):
		var coin := Node3D.new()
		coin.position = Vector3(x, 1.15, z - float(i) * 2.0)
		var mesh := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.43
		cylinder.bottom_radius = 0.43
		cylinder.height = 0.13
		mesh.mesh = cylinder
		mesh.material_override = coin_mat
		mesh.rotation.x = PI * 0.5
		coin.add_child(mesh)
		add_child(coin)
		coins.append(coin)

func _make_obstacle(z: float, x: float) -> void:
	var obstacle := Node3D.new()
	obstacle.position = Vector3(x, 0.65, z)
	var body := _box(Vector3(1.65, 1.25, 1.25), obstacle_mat)
	obstacle.add_child(body)
	var stripe := _box(Vector3(1.7, 0.16, 1.3), stripe_mat)
	stripe.position.y = 0.25
	obstacle.add_child(stripe)
	add_child(obstacle)
	obstacles.append(obstacle)

func _make_ramp(z: float) -> void:
	var ramp := _box(Vector3(5.6, 0.38, 5.0), _mat(Color(0.12,0.75,0.9)))
	ramp.position = Vector3(0, 0.18, z)
	ramp.rotation.x = deg_to_rad(-12)
	add_child(ramp)
	var label := Label3D.new()
	label.text = "JUMP!"
	label.font_size = 48
	label.position = Vector3(0, 0.9, 0)
	label.modulate = Color(1.0, 0.95, 0.55)
	ramp.add_child(label)
	obstacles.append(ramp)

func _check_pickups_and_hits() -> void:
	for coin in coins:
		if is_instance_valid(coin) and absf(coin.position.z - car.position.z) < 1.25 and absf(coin.position.x - car.position.x) < 1.35 and absf(car.position.y - coin.position.y) < 1.8:
			run_coins += coin_multiplier
			coin.queue_free()
	for item in obstacles:
		if not is_instance_valid(item): continue
		var dz := absf(item.position.z - car.position.z)
		if item.rotation.x != 0.0 and dz < 2.4 and absf(item.position.x - car.position.x) < 3.0 and jump_height < 0.2:
			jump_velocity = 10.0 + float(turbo_level) * 1.5
			item.queue_free()
		elif item.rotation.x == 0.0 and dz < 1.15 and absf(item.position.x - car.position.x) < 1.35 and jump_height < 0.75:
			_crash()

func _animate_pickups(delta: float) -> void:
	for coin in coins:
		if is_instance_valid(coin):
			coin.rotate_y(delta * 2.8)
	for item in obstacles:
		if is_instance_valid(item) and item.rotation.x != 0.0:
			item.position.y = 0.18 + sin(Time.get_ticks_msec() * 0.002) * 0.035

func _recycle_course() -> void:
	if not road_segments.is_empty() and car.position.z < road_segments[road_segments.size() - 1].position.z + 360.0:
		_make_road_segment(road_segments[road_segments.size() - 1].position.z - SEGMENT_LENGTH)
	for coin in coins:
		if is_instance_valid(coin) and coin.position.z > car.position.z + 15.0:
			coin.queue_free()
	for item in obstacles:
		if is_instance_valid(item) and item.position.z > car.position.z + 15.0:
			item.queue_free()
	coins = coins.filter(func(n): return is_instance_valid(n))
	obstacles = obstacles.filter(func(n): return is_instance_valid(n))
	if coins.size() < 45:
		var base_z := car.position.z - 300.0
		for i in range(18):
			_make_coin_line(base_z - float(i) * 12.0, [-3.1,0.0,3.1][i % 3], 3)
		for i in range(5):
			_make_obstacle(base_z - 20.0 - float(i) * 42.0, [-3.1,0.0,3.1][i % 3])
		for i in range(2):
			_make_ramp(base_z - 55.0 - float(i) * 105.0)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 66.0
	camera.position = Vector3(0, 7.2, 12.5)
	add_child(camera)
	camera.make_current()
	camera.look_at(Vector3(0, 0.8, -8), Vector3.UP)

func _update_camera(delta: float) -> void:
	var target := car.global_position + Vector3(0, 7.0, 12.0)
	camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-5.5 * delta))
	camera.look_at(car.global_position + Vector3(0, 0.8, -8.0), Vector3.UP)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var hud := Panel.new()
	hud.position = Vector2(18, 18)
	hud.size = Vector2(310, 116)
	hud.modulate = Color(1,1,1,0.92)
	root.add_child(hud)
	distance_label = _label(hud, "DISTANCE  0 m", Vector2(16, 12), 25)
	coin_label = _label(hud, "COINS  0", Vector2(16, 48), 25)
	speed_label = _label(hud, "SPEED  18", Vector2(16, 82), 19)
	_add_button(root, "‹", Vector2(22, -142), Vector2(100, 100), func(): left_pressed = true, func(): left_pressed = false)
	_add_button(root, "›", Vector2(142, -142), Vector2(100, 100), func(): right_pressed = true, func(): right_pressed = false)
	var garage_btn := Button.new()
	garage_btn.text = "GARAGE"
	garage_btn.position = Vector2(-150, 22)
	garage_btn.anchor_left = 1
	garage_btn.anchor_right = 1
	garage_btn.size = Vector2(130, 52)
	root.add_child(garage_btn)
	garage_btn.pressed.connect(_open_garage)
	message_label = _label(root, "", Vector2(0, 220), 34)
	message_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	garage_panel = Panel.new()
	garage_panel.set_anchors_preset(Control.PRESET_CENTER)
	garage_panel.position = Vector2(-250, -300)
	garage_panel.size = Vector2(500, 600)
	garage_panel.visible = false
	root.add_child(garage_panel)
	_label(garage_panel, "CAR GARAGE", Vector2(30, 25), 34)
	_add_garage_upgrade(garage_panel, "ENGINE  + SPEED", Vector2(35, 115), "engine")
	_add_garage_upgrade(garage_panel, "COIN INCOME  +", Vector2(35, 205), "income")
	_add_garage_upgrade(garage_panel, "TURBO  + JUMP", Vector2(35, 295), "turbo")
	var close := Button.new()
	close.text = "BACK TO RACE"
	close.position = Vector2(35, 430)
	close.size = Vector2(420, 72)
	garage_panel.add_child(close)
	close.pressed.connect(_close_garage)
	var restart := Button.new()
	restart.text = "RESTART"
	restart.position = Vector2(-145, -75)
	restart.size = Vector2(290, 65)
	restart.anchor_left = 0.5
	restart.anchor_right = 0.5
	restart.anchor_top = 0.5
	restart.anchor_bottom = 0.5
	restart.visible = false
	root.add_child(restart)
	restart.pressed.connect(_restart)
	set_meta("restart_button", restart)

func _add_garage_upgrade(parent: Control, title: String, pos: Vector2, kind: String) -> void:
	var button := Button.new()
	button.text = title + "   UPGRADE"
	button.position = pos
	button.size = Vector2(430, 66)
	parent.add_child(button)
	button.pressed.connect(func(): _buy_upgrade(kind))

func _buy_upgrade(kind: String) -> void:
	var cost := 30 + (engine_level + income_level + turbo_level) * 25
	if total_coins < cost: return
	total_coins -= cost
	match kind:
		"engine": engine_level += 1
		"income": income_level += 1; coin_multiplier += 1
		"turbo": turbo_level += 1
	_save_game()
	if is_instance_valid(car): car.apply_upgrade(engine_level + turbo_level)
	_update_hud()

func _open_garage() -> void:
	if crashed: return
	garage_open = true
	garage_panel.visible = true
	_save_game()

func _close_garage() -> void:
	garage_open = false
	garage_panel.visible = false

func _crash() -> void:
	if crashed: return
	crashed = true
	speed = 0.0
	total_coins += run_coins
	run_coins = 0
	_save_game()
	message_label.text = "CRASH!  DISTANCE: " + str(int(distance)) + " m"
	var b: Button = get_meta("restart_button")
	b.visible = true

func _restart() -> void:
	distance = 0.0
	run_coins = 0
	speed = 18.0 + float(engine_level) * 1.8
	lane_x = 0.0
	jump_height = 0.0
	jump_velocity = 0.0
	crashed = false
	car.position = Vector3(0, 0.2, 0)
	car.rotation = Vector3.ZERO
	message_label.text = ""
	var b: Button = get_meta("restart_button")
	b.visible = false
	for n in coins + obstacles:
		if is_instance_valid(n): n.queue_free()
	coins.clear()
	obstacles.clear()
	_spawn_course()

func _update_hud() -> void:
	if distance_label:
		distance_label.text = "DISTANCE  " + str(int(distance)) + " m"
		coin_label.text = "COINS  " + str(total_coins + run_coins)
		speed_label.text = "SPEED  " + str(int(speed))

func _label(parent: Control, value: String, pos: Vector2, size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color(0.08,0.12,0.2))
	parent.add_child(label)
	return label

func _add_button(parent: Control, title: String, pos: Vector2, size: Vector2, down: Callable, up: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.position = pos
	button.size = size
	button.anchor_top = 1
	button.anchor_bottom = 1
	button.add_theme_font_size_override("font_size", 48)
	parent.add_child(button)
	button.button_down.connect(down)
	button.button_up.connect(up)

func _box(size: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	return node

func _mat(color: Color, metallic: float = 0.0, roughness: float = 0.65) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "coins", total_coins)
	cfg.set_value("save", "engine", engine_level)
	cfg.set_value("save", "income", income_level)
	cfg.set_value("save", "turbo", turbo_level)
	cfg.set_value("save", "best", best_distance)
	cfg.save(SAVE_PATH)

func _load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		total_coins = int(cfg.get_value("save", "coins", 0))
		engine_level = int(cfg.get_value("save", "engine", 0))
		income_level = int(cfg.get_value("save", "income", 0))
		turbo_level = int(cfg.get_value("save", "turbo", 0))
		best_distance = float(cfg.get_value("save", "best", 0.0))
		coin_multiplier = 1 + income_level
