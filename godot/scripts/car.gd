extends Node3D
class_name PlayerCar

var wheel_nodes: Array[MeshInstance3D] = []
var paint := Color(0.95, 0.16, 0.08)
var body_material: ShaderMaterial

func _ready() -> void:
	_build_car()

func _build_car() -> void:
	body_material = ShaderMaterial.new()
	body_material.shader = preload("res://shaders/car_paint.gdshader")
	body_material.set_shader_parameter("paint_color", paint)
	var body_mat: Material = body_material
	var glass := _mat(Color(0.025,0.12,0.2),0.72,0.12)
	glass.clearcoat_enabled = true
	glass.clearcoat = 1.0
	glass.clearcoat_roughness = 0.08
	var dark := _mat(Color(0.025,0.03,0.045),0.1,0.8)
	var chrome := _mat(Color(0.72,0.82,0.9),0.92,0.12)
	_part(Vector3(2.05,0.55,3.8),Vector3(0,0.72,0),body_mat)
	_part(Vector3(1.62,0.72,1.8),Vector3(0,1.27,0.05),glass)
	_part(Vector3(1.75,0.18,1.25),Vector3(0,0.98,-1.15),body_mat)
	_part(Vector3(1.68,0.14,1.05),Vector3(0,1.68,0.18),body_mat)
	_part(Vector3(2.12,0.2,0.22),Vector3(0,0.48,-1.98),dark)
	_part(Vector3(2.12,0.2,0.22),Vector3(0,0.48,1.98),dark)
	for x in [-0.68,0.68]:
		var lamp := _part(Vector3(0.48,0.17,0.09),Vector3(x,0.83,-1.96),_mat(Color(1.0,0.9,0.62),0.1,0.15))
		var tail := _part(Vector3(0.46,0.16,0.09),Vector3(x,0.83,1.96),_mat(Color(1.0,0.025,0.035)))
	for x in [-0.98,0.98]:
		for z in [-1.25,1.25]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.43
			cylinder.bottom_radius = 0.43
			cylinder.height = 0.28
			wheel.mesh = cylinder
			wheel.material_override = dark
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(x,0.43,z)
			add_child(wheel)
			wheel_nodes.append(wheel)
			var hub := MeshInstance3D.new()
			var hubmesh := CylinderMesh.new()
			hubmesh.top_radius = 0.21
			hubmesh.bottom_radius = 0.21
			hubmesh.height = 0.3
			hub.mesh = hubmesh
			hub.material_override = chrome
			hub.rotation.z = PI * 0.5
			hub.position = wheel.position
			add_child(hub)
	var spoiler := _part(Vector3(1.9,0.12,0.42),Vector3(0,1.35,1.72),dark)
	for x in [-0.65,0.65]:
		_part(Vector3(0.12,0.55,0.12),Vector3(x,1.15,1.72),chrome)
	var glow := _mat(Color(0.08,0.42,1.0),0.25,0.25)
	glow.emission_enabled = true
	glow.emission = Color(0.04,0.24,1.0)
	glow.emission_energy_multiplier = 1.4
	_part(Vector3(1.65,0.045,2.7),Vector3(0,0.39,0.0),glow)

func _part(size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	add_child(node)
	return node

func _mat(color: Color, metallic: float = 0.0, roughness: float = 0.5) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func apply_upgrade(level: int) -> void:
	var colors := [Color(0.95,0.16,0.08), Color(0.08,0.62,1.0), Color(0.55,0.18,0.95), Color(1.0,0.58,0.05), Color(0.12,0.88,0.48)]
	paint = colors[posmod(level, colors.size())]
	if is_instance_valid(body_material):
		body_material.set_shader_parameter("paint_color", paint)
