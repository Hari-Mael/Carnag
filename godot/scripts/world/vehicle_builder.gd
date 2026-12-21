class_name VehicleBuilder
extends RefCounted

const GLASS := Color(0.12, 0.18, 0.24)
const CHROME := Color(0.8, 0.82, 0.84)
const TIRE := Color(0.07, 0.07, 0.07)
const RIM := Color(0.66, 0.68, 0.72)
const HEADLIGHT := Color(1.0, 0.96, 0.7)
const TAIL_LIGHT := Color(0.8, 0.08, 0.08)
const DARK_TRIM := Color(0.14, 0.14, 0.16)
const DESTINATION := Color(1.0, 0.8, 0.1)


static func build_bus(root: Node3D, size: Vector3, body: Color, trim: Color) -> void:
	var half_w := size.x * 0.5
	var half_l := size.z * 0.5
	var height := size.y
	_part(root, Vector3(size.x, 0.45, size.z), Vector3(0.0, 0.5, 0.0), DARK_TRIM)
	_part(root, Vector3(size.x, height - 0.9, size.z - 1.6), Vector3(0.0, 0.5 + (height - 0.9) * 0.5, 0.8), body)
	_part(root, Vector3(size.x - 0.12, height - 1.3, 1.2), Vector3(0.0, 0.5 + (height - 1.3) * 0.5, -half_l + 0.6), body)
	_part(root, Vector3(size.x - 0.2, 0.22, size.z - 0.2), Vector3(0.0, height + 0.42, 0.0), body.lightened(0.12))
	_part(root, Vector3(size.x - 0.35, 0.3, 1.4), Vector3(0.0, height + 0.62, 1.2), CHROME)
	_part(root, Vector3(size.x - 0.5, 1.15, 0.07), Vector3(0.0, height - 0.45, -half_l + 0.15), GLASS, Vector3(-28.0, 0.0, 0.0))
	_part(root, Vector3(size.x - 0.3, 0.08, 0.5), Vector3(0.0, height + 0.05, -half_l + 0.5), DARK_TRIM)
	_part(root, Vector3(size.x - 0.5, 0.26, 0.05), Vector3(0.0, height + 0.12, -half_l + 0.02), DESTINATION)
	_part(root, Vector3(size.x + 0.02, 0.16, size.z - 1.4), Vector3(0.0, height * 0.5 + 0.1, 0.8), trim)
	for side in [-1.0, 1.0]:
		var x: float = side * (half_w + 0.01)
		for index in range(4):
			_part(root, Vector3(0.05, 0.95, 1.45), Vector3(x, 2.45, -half_l + 2.4 + index * 1.6), GLASS)
		_part(root, Vector3(0.06, 1.95, 1.0), Vector3(side * (half_w + 0.02), 1.65, -half_l + 1.3), GLASS)
		_part(root, Vector3(0.07, 0.25, size.z - 0.4), Vector3(side * (half_w + 0.02), 0.9, 0.0), DARK_TRIM)
		_part(root, Vector3(0.22, 0.36, 0.08), Vector3(side * (half_w + 0.28), 2.9, -half_l + 0.7), DARK_TRIM)
		_part(root, Vector3(0.08, 0.08, 0.6), Vector3(side * (half_w + 0.12), 2.9, -half_l + 0.7), CHROME)
		_part(root, Vector3(0.34, 0.2, 0.06), Vector3(side * 0.82, 1.35, -half_l - 0.02), HEADLIGHT)
		_part(root, Vector3(0.3, 0.22, 0.06), Vector3(side * 0.82, 1.35, half_l + 0.02), TAIL_LIGHT)
	_part(root, Vector3(size.x - 0.6, 0.42, 0.06), Vector3(0.0, 0.92, -half_l - 0.02), DARK_TRIM)
	_part(root, Vector3(size.x, 0.32, 0.26), Vector3(0.0, 0.55, -half_l - 0.1), DARK_TRIM)
	_part(root, Vector3(size.x, 0.32, 0.26), Vector3(0.0, 0.55, half_l + 0.1), DARK_TRIM)
	for side in [-1.0, 1.0]:
		for z in [-half_l + 1.4, half_l - 1.5]:
			_part(root, Vector3(0.2, 0.2, 1.1), Vector3(side * (half_w + 0.02), 1.05, z), DARK_TRIM)
			_wheel(root, Vector3(side * (half_w - 0.02), 0.5, z))


static func _wheel(root: Node3D, pos: Vector3) -> void:
	var tire := MeshInstance3D.new()
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.5
	tire_mesh.bottom_radius = 0.5
	tire_mesh.height = 0.4
	tire.mesh = tire_mesh
	tire.material_override = _material(TIRE)
	tire.position = pos
	tire.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	root.add_child(tire)
	var rim := MeshInstance3D.new()
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = 0.28
	rim_mesh.bottom_radius = 0.28
	rim_mesh.height = 0.42
	rim.mesh = rim_mesh
	rim.material_override = _material(RIM)
	rim.position = pos
	rim.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	root.add_child(rim)


static func _part(root: Node3D, size: Vector3, pos: Vector3, color: Color, rotation: Vector3 = Vector3.ZERO) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	mesh_instance.rotation_degrees = rotation
	root.add_child(mesh_instance)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
