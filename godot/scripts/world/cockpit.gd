class_name Cockpit
extends RefCounted

var host: BusInterior
var root: Node3D
var speed_label: Label3D


func _init(owner: BusInterior, front: float) -> void:
	host = owner
	root = Node3D.new()
	root.position = Vector3(0.0, 0.0, front + 0.4)
	host.add_child(root)


func eye() -> Vector3:
	return Vector3.ZERO


func look() -> Vector3:
	return Vector3(0.0, -0.5, -1.6)


func steer(steer_input: float) -> void:
	if host._steering != null:
		host._steering.rotation_degrees = Vector3(70.0, 0.0, -steer_input * BusInterior.STEERING_MAX_DEGREES)
		host._hands.rotation_degrees = Vector3(70.0, 0.0, -steer_input * BusInterior.STEERING_MAX_DEGREES * 0.3)


func build() -> void:
	pass


func build_seats(_count: int) -> Array:
	return []


func _box(size: Vector3, at: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return WorldKit.box(root, size, at, material, rotation)


func _bar(from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	host._rod(root, from, to, radius, material)


func _disc(radius: float, depth: float, at: Vector3, material: Material, tilt: float = 90.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius
	mesh.height = depth
	mesh.radial_segments = 40
	return WorldKit.add(root, mesh, at, material, Vector3(tilt, 0.0, 0.0))


func _ring(radius: float, thickness: float, at: Vector3, material: Material) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - thickness
	mesh.outer_radius = radius
	mesh.rings = 48
	mesh.ring_segments = 10
	WorldKit.add(root, mesh, at, material, Vector3(90.0, 0.0, 0.0))


func _label(value: String, at: Vector3, height: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = value
	label.font = UiKit.font(700)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.modulate = color
	label.outline_size = 0
	label.position = at
	root.add_child(label)
	return label


func _sheet(points: Array, material: StandardMaterial3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(points.size() - 1):
		var near: Array = points[row]
		var far: Array = points[row + 1]
		for column in range(near.size() - 1):
			for corner in [near[column], far[column], near[column + 1], near[column + 1], far[column], far[column + 1]]:
				surface.add_vertex(corner)
	surface.generate_normals()
	var two_sided := material.duplicate() as StandardMaterial3D
	two_sided.cull_mode = BaseMaterial3D.CULL_DISABLED
	var instance := MeshInstance3D.new()
	instance.mesh = surface.commit()
	instance.material_override = two_sided
	root.add_child(instance)


func _loft(sections: Array, half_width: float, material: StandardMaterial3D) -> void:
	var rows: Array = []
	for section in sections:
		var row: Array = []
		for step in range(13):
			var x := lerpf(-half_width, half_width, step / 12.0)
			var droop := pow(absf(x) / half_width, 4.0) * 0.035
			row.append(Vector3(x, section.y - droop, section.x))
		rows.append(row)
	_sheet(rows, material)


func _gauge(at: Vector3, dial: Color, radius: float) -> Node3D:
	var needle := host._gauge(at, dial, radius)
	var pivot := needle.get_parent() as Node3D
	host.remove_child(pivot)
	root.add_child(pivot)
	return needle
