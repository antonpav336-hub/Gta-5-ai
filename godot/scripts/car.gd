extends RigidBody3D
class_name PlayerCar

var wheel_nodes: Array[MeshInstance3D] = []
var wheel_offsets := [
	Vector3(-0.88, -0.28, -1.35), Vector3(0.88, -0.28, -1.35),
	Vector3(-0.88, -0.28, 1.25), Vector3(0.88, -0.28, 1.25)
]
var steering := 0.0
var throttle := 0.0
var braking := false
var damage := 0.0
var hood: MeshInstance3D
var front_bumper: MeshInstance3D
var rear_bumper: MeshInstance3D
var body_mesh: MeshInstance3D
var hit_cooldown := 0.0

func _ready() -> void:
	mass = 1150.0
	gravity_scale = 1.0
	linear_damp = 0.08
	angular_damp = 1.8
	continuous_cd = true
	can_sleep = false
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 0.72, 4.3)
	collision.shape = shape
	collision.position.y = 0.63
	add_child(collision)
	_build_visuals()
	body_entered.connect(_on_body_entered)

func _build_visuals() -> void:
	var paint := _mat(Color(0.72, 0.08, 0.045), 0.28, 0.72)
	var dark := _mat(Color(0.035, 0.045, 0.055), 0.72)
	var glass := _mat(Color(0.035, 0.13, 0.19), 0.12, 0.35)
	var metal := _mat(Color(0.48, 0.51, 0.55), 0.25, 0.8)
	body_mesh = _box("Main body", Vector3(1.9, 0.58, 4.15), Vector3(0, 0.65, 0), paint)
	_box("Cabin", Vector3(1.55, 0.76, 1.95), Vector3(0, 1.25, -0.12), glass)
	hood = _box("Hood", Vector3(1.72, 0.18, 1.35), Vector3(0, 0.94, -1.32), paint)
	_box("Roof", Vector3(1.48, 0.12, 1.35), Vector3(0, 1.68, 0.05), paint)
	front_bumper = _box("Front bumper", Vector3(1.98, 0.2, 0.22), Vector3(0, 0.43, -2.13), metal)
	rear_bumper = _box("Rear bumper", Vector3(1.98, 0.2, 0.22), Vector3(0, 0.43, 2.13), metal)
	for x in [-0.58, 0.58]:
		_box("Headlamp", Vector3(0.42, 0.16, 0.08), Vector3(x, 0.78, -2.12), _mat(Color(1.0, 0.88, 0.58), 0.18, 0.25))
		_box("Tail lamp", Vector3(0.42, 0.15, 0.08), Vector3(x, 0.78, 2.12), _mat(Color(0.85, 0.025, 0.018), 0.2))
	_box("Front grille", Vector3(0.8, 0.2, 0.06), Vector3(0, 0.58, -2.18), dark)
	for i in range(4):
		var wheel := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.39
		cylinder.bottom_radius = 0.39
		cylinder.height = 0.28
		wheel.mesh = cylinder
		wheel.material_override = dark
		wheel.rotation.z = PI / 2.0
		wheel.position = wheel_offsets[i]
		add_child(wheel)
		wheel_nodes.append(wheel)
		var hub := MeshInstance3D.new()
		var hubmesh := CylinderMesh.new()
		hubmesh.top_radius = 0.19
		hubmesh.bottom_radius = 0.19
		hubmesh.height = 0.3
		hub.mesh = hubmesh
		hub.material_override = metal
		hub.rotation.z = PI / 2.0
		hub.position = wheel_offsets[i]
		add_child(hub)

func _physics_process(delta: float) -> void:
	hit_cooldown = maxf(0.0, hit_cooldown - delta)
	steering = Input.get_axis("steer_right", "steer_left")
	throttle = Input.get_action_strength("accelerate") - Input.get_action_strength("reverse")
	braking = Input.is_action_pressed("brake")
	var forward := -global_transform.basis.z
	var speed := linear_velocity.dot(forward)
	var speed_factor := clampf(1.0 - absf(speed) / 55.0, 0.18, 1.0)
	var drive_force := 9000.0 if throttle >= 0.0 else 4800.0
	apply_central_force(forward * throttle * drive_force * speed_factor)
	if braking:
		apply_central_force(-linear_velocity * 170.0)
	apply_torque(Vector3.UP * steering * clampf(absf(speed) * 170.0, 0.0, 5200.0) * signf(speed if absf(speed) > 0.5 else 1.0))
	# Four raycast suspension points keep the chassis planted while allowing jumps.
	var space := get_world_3d().direct_space_state
	for i in range(4):
		var local_point: Vector3 = wheel_offsets[i]
		var origin := global_transform * (local_point + Vector3(0, 0.2, 0))
		var end := origin + Vector3.DOWN * 0.82
		var query := PhysicsRayQueryParameters3D.create(origin, end)
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var distance: float = origin.distance_to(hit.position)
			var compression := clampf(0.62 - distance, 0.0, 0.42)
			var point_velocity := linear_velocity + angular_velocity.cross(hit.position - global_position)
			var spring_force := compression * 26500.0 - point_velocity.dot(Vector3.UP) * 2200.0
			apply_force(Vector3.UP * maxf(0.0, spring_force), hit.position - global_position)
			var wheel: MeshInstance3D = wheel_nodes[i]
			wheel.global_position = hit.position + Vector3.UP * 0.38
			wheel.rotate_object_local(Vector3.RIGHT, -speed * delta / 0.39)
		else:
			wheel_nodes[i].position = wheel_offsets[i]
	# Grip reduces sideways sliding without removing arcade-style drift.
	var right := global_transform.basis.x
	var lateral := linear_velocity.dot(right)
	apply_central_force(-right * lateral * (1050.0 if absf(speed) < 24.0 else 420.0))
	if absf(speed) > 0.2:
		apply_torque(Vector3.UP * -steering * speed * 22.0)

func _on_body_entered(_body: Node) -> void:
	if hit_cooldown > 0.0 or linear_velocity.length() < 5.0:
		return
	hit_cooldown = 0.45
	damage = minf(1.0, damage + linear_velocity.length() / 65.0)
	var dent := 0.12 + damage * 0.22
	hood.position.y = 0.94 - dent
	hood.position.z = -1.32 + dent * 0.45
	front_bumper.position.z = -2.13 + dent * 0.7
	rear_bumper.position.z = 2.13 - dent * 0.25
	body_mesh.scale.y = maxf(0.78, 1.0 - damage * 0.12)

func _box(label: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = pos
	mesh.name = label
	add_child(mesh)
	return mesh

func _mat(color: Color, metallic: float = 0.0, roughness: float = 0.55) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material
