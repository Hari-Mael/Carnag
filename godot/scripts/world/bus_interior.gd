class_name BusInterior
extends Node3D

const SEAT_BASE := Vector3(0.42, 0.12, 0.42)
const SEAT_BACK := Vector3(0.42, 0.5, 0.08)
const ROW_SPACING := 0.72
const COLUMN_X := [-0.95, -0.45, 0.45, 0.95]
const FIRST_ROW_Z := -1.2
const SPEED_MAX_KMH := 120.0
const GAUGE_SWEEP_DEGREES := 270.0
const STEERING_MAX_DEGREES := 120.0
const EMPTY_SEAT := Color(0.32, 0.32, 0.36)
const OCCUPIED_SEAT := Color(0.18, 0.62, 0.3)
const PASSENGER_COLORS := [
	Color(0.9, 0.75, 0.2), Color(0.25, 0.55, 0.9), Color(0.85, 0.35, 0.35),
	Color(0.6, 0.4, 0.8), Color(0.95, 0.6, 0.2), Color(0.3, 0.75, 0.75),
]

var _materials: Dictionary = {}
var _seats: Array = []
var _steering: Node3D
var _speed_needle: Node3D
var _fuel_needle: Node3D
var _health_needle: Node3D


func build(capacity: int) -> void:
	for child in get_children():
		child.queue_free()
	_seats.clear()
	_build_shell()
	_build_cockpit()
	_build_seats(capacity)


func update_passengers(occupied: int) -> void:
	for index in range(_seats.size()):
		var seat: Dictionary = _seats[index]
		var is_occupied := index < occupied
		(seat["base"] as MeshInstance3D).material_override = _material(OCCUPIED_SEAT if is_occupied else EMPTY_SEAT)
		(seat["back"] as MeshInstance3D).material_override = _material(OCCUPIED_SEAT if is_occupied else EMPTY_SEAT)
		(seat["head"] as MeshInstance3D).visible = is_occupied
		if is_occupied:
			(seat["head"] as MeshInstance3D).material_override = _material(PASSENGER_COLORS[index % PASSENGER_COLORS.size()])


func update_dashboard(speed_kmh: float, fuel_percent: float, health_percent: float) -> void:
	if _speed_needle == null:
		return
	_speed_needle.rotation_degrees = Vector3(0.0, 0.0, _gauge_angle(speed_kmh, SPEED_MAX_KMH))
	_fuel_needle.rotation_degrees = Vector3(0.0, 0.0, _gauge_angle(fuel_percent, 100.0))
	_health_needle.rotation_degrees = Vector3(0.0, 0.0, _gauge_angle(health_percent, 100.0))


func update_steering(steer_input: float) -> void:
	if _steering != null:
		_steering.rotation_degrees = Vector3(70.0, 0.0, -steer_input * STEERING_MAX_DEGREES)


func seat_count() -> int:
	return _seats.size()


func _gauge_angle(value: float, max_value: float) -> float:
	var ratio := clampf(value / max_value, 0.0, 1.0)
	return -GAUGE_SWEEP_DEGREES * 0.5 + ratio * GAUGE_SWEEP_DEGREES


func _build_shell() -> void:
	_add_box(Vector3(2.3, 0.05, 6.0), Vector3(0.0, 0.03, 0.0), Color(0.18, 0.18, 0.2))
	var glass := _glass_material()
	_add_box_with(Vector3(2.2, 0.9, 0.05), Vector3(0.0, 1.85, -3.0), glass)
	for side in [-1.0, 1.0]:
		_add_box_with(Vector3(0.05, 0.9, 5.2), Vector3(1.15 * side, 1.9, 0.0), glass)
		for row in range(6):
			_add_box(Vector3(0.04, 0.05, 0.6), Vector3(1.05 * side, 2.95, -2.2 + row * 0.8), Color(0.25, 0.25, 0.28))
	_add_box(Vector3(2.3, 0.08, 6.0), Vector3(0.0, 2.7, 0.0), Color(0.22, 0.22, 0.25))
	_add_box(Vector3(0.6, 0.05, 0.4), Vector3(1.35, 0.1, -2.6), Color(0.3, 0.3, 0.32))
	_add_box(Vector3(0.05, 1.4, 0.9), Vector3(1.2, 1.4, -2.6), Color(0.2, 0.22, 0.26))
	var mirror := _add_box(Vector3(0.35, 0.12, 0.05), Vector3(0.0, 2.35, -2.8), Color(0.1, 0.1, 0.12))
	mirror.rotation_degrees = Vector3(0.0, 0.0, 0.0)


func _build_cockpit() -> void:
	_add_box(Vector3(2.2, 0.55, 0.7), Vector3(0.0, 1.45, -2.6), Color(0.14, 0.14, 0.16))
	_add_box(Vector3(2.2, 0.12, 0.8), Vector3(0.0, 1.78, -2.55), Color(0.1, 0.1, 0.12))
	var column := _add_box(Vector3(0.08, 0.6, 0.08), Vector3(-0.4, 1.55, -2.25), Color(0.2, 0.2, 0.22))
	column.rotation_degrees = Vector3(-30.0, 0.0, 0.0)
	_steering = Node3D.new()
	_steering.position = Vector3(-0.4, 1.7, -2.15)
	add_child(_steering)
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.1
	torus.outer_radius = 0.2
	wheel.mesh = torus
	wheel.material_override = _material(Color(0.08, 0.08, 0.08))
	_steering.add_child(wheel)
	var hub := MeshInstance3D.new()
	var hub_box := BoxMesh.new()
	hub_box.size = Vector3(0.12, 0.12, 0.05)
	hub.mesh = hub_box
	hub.material_override = _material(Color(0.5, 0.5, 0.5))
	_steering.add_child(hub)
	_speed_needle = _gauge(Vector3(-0.1, 1.5, -2.2), Color(0.95, 0.95, 0.95))
	_fuel_needle = _gauge(Vector3(0.3, 1.5, -2.2), Color(0.95, 0.85, 0.3))
	_health_needle = _gauge(Vector3(0.7, 1.5, -2.2), Color(0.5, 0.85, 0.95))
	_add_box(Vector3(0.1, 0.1, 0.06), Vector3(-0.85, 1.55, -2.2), Color(0.8, 0.2, 0.2))
	_add_box(Vector3(0.4, 0.06, 0.06), Vector3(0.95, 1.52, -2.2), Color(0.2, 0.6, 0.9))
	_add_box(Vector3(0.06, 0.4, 0.06), Vector3(1.05, 1.6, -2.2), Color(0.9, 0.9, 0.9))


func _gauge(pos: Vector3, face_color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	var disc := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.16
	cylinder.bottom_radius = 0.16
	cylinder.height = 0.02
	disc.mesh = cylinder
	disc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	disc.material_override = _material(face_color)
	pivot.add_child(disc)
	var needle := MeshInstance3D.new()
	var needle_box := BoxMesh.new()
	needle_box.size = Vector3(0.02, 0.14, 0.02)
	needle.mesh = needle_box
	needle.position = Vector3(0.0, 0.07, -0.02)
	needle.material_override = _material(Color(0.9, 0.1, 0.1))
	var holder := Node3D.new()
	holder.add_child(needle)
	pivot.add_child(holder)
	return holder


func _build_seats(capacity: int) -> void:
	for index in range(capacity):
		var row := index / COLUMN_X.size()
		var column := index % COLUMN_X.size()
		var base_pos := Vector3(COLUMN_X[column], 0.5, FIRST_ROW_Z - row * ROW_SPACING)
		var base := _add_box(SEAT_BASE, base_pos, EMPTY_SEAT)
		var back := _add_box(SEAT_BACK, base_pos + Vector3(0.0, 0.3, -0.25), EMPTY_SEAT)
		var head := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.13
		sphere.height = 0.26
		head.mesh = sphere
		head.position = base_pos + Vector3(0.0, 0.75, -0.25)
		head.visible = false
		add_child(head)
		_seats.append({"base": base, "back": back, "head": head})
	var rows := ceili(float(capacity) / COLUMN_X.size())
	_add_box(Vector3(0.12, 0.02, rows * ROW_SPACING + 0.4), Vector3(0.0, 0.01, FIRST_ROW_Z - (rows - 1) * ROW_SPACING * 0.5), Color(0.25, 0.22, 0.2))
	_add_box(Vector3(0.9, 0.15, 0.35), Vector3(1.0, 0.1, 1.9), Color(0.55, 0.4, 0.25))
	_add_box(Vector3(0.05, 2.0, 0.05), Vector3(-1.1, 1.0, 1.9), Color(0.8, 0.8, 0.8))


func _add_box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	return _add_box_with(size, pos, _material(color))


func _add_box_with(size: Vector3, pos: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	mesh_instance.position = pos
	add_child(mesh_instance)
	return mesh_instance


func _glass_material() -> StandardMaterial3D:
	var key := "glass"
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.6, 0.8, 0.95, 0.25)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = material
	return _materials[key]


func _material(color: Color) -> StandardMaterial3D:
	var key := "%s" % color
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_materials[key] = material
	return _materials[key]
