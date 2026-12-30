class_name BusInterior
extends Node3D

const SPEED_MAX_KMH := 120.0
const GAUGE_SWEEP_DEGREES := 270.0
const STEERING_MAX_DEGREES := 120.0
const PASSENGER_COLORS := [
	Color(0.9, 0.75, 0.2), Color(0.25, 0.55, 0.9), Color(0.85, 0.35, 0.35),
	Color(0.6, 0.4, 0.8), Color(0.95, 0.6, 0.2), Color(0.3, 0.75, 0.75),
]
const STYLES := {
	"mercedes-sprinter": "van",
	"renault-master": "van",
	"mazda-tct": "minibus",
	"hyundai-county": "coach",
	"mazda-bt50": "pickup",
	"kia-carnival": "leather",
}
const STYLE_LOOK := {
	"van": {"seat": Color(0.36, 0.37, 0.4), "ceiling": Color(0.32, 0.22, 0.15), "dash": Color(0.22, 0.22, 0.24), "floor": Color(0.2, 0.2, 0.22), "wall": Color(0.3, 0.3, 0.33)},
	"minibus": {"seat": Color(0.4, 0.41, 0.44), "ceiling": Color(0.85, 0.85, 0.86), "dash": Color(0.4, 0.4, 0.42), "floor": Color(0.25, 0.25, 0.27), "wall": Color(0.88, 0.88, 0.9)},
	"coach": {"seat": Color(0.3, 0.3, 0.34), "ceiling": Color(0.9, 0.9, 0.92), "dash": Color(0.3, 0.3, 0.33), "floor": Color(0.22, 0.22, 0.24), "wall": Color(0.85, 0.85, 0.88)},
	"pickup": {"seat": Color(0.1, 0.1, 0.12), "ceiling": Color(0.12, 0.12, 0.14), "dash": Color(0.12, 0.12, 0.14), "floor": Color(0.1, 0.1, 0.11), "wall": Color(0.16, 0.16, 0.18)},
	"leather": {"seat": Color(0.86, 0.82, 0.74), "ceiling": Color(0.93, 0.92, 0.9), "dash": Color(0.88, 0.84, 0.77), "floor": Color(0.5, 0.48, 0.44), "wall": Color(0.9, 0.87, 0.8)},
}

var _materials: Dictionary = {}
var _seats: Array = []
var _steering: Node3D
var _speed_needle: Node3D
var _fuel_needle: Node3D
var _health_needle: Node3D
var _style := "van"
var _length := 6.0
var _width := 2.2
var _height := 2.9
var _front := -2.4


func build(capacity: int, vehicle_id: String = "mercedes-sprinter") -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	_seats.clear()
	var spec: Dictionary = VehicleBuilder.SPECS.get(vehicle_id, VehicleBuilder.SPECS["mercedes-sprinter"])
	_length = float(spec["length"])
	_width = float(spec["width"])
	_height = float(spec["height"])
	_style = String(STYLES.get(vehicle_id, "coach"))
	_front = -_length * 0.5 + 0.6
	_build_shell()
	_build_dashboard()
	_build_seats(capacity)


func update_passengers(occupied: int) -> void:
	for index in range(_seats.size()):
		var seat: Dictionary = _seats[index]
		var head: MeshInstance3D = seat["head"]
		head.visible = index < occupied
		if head.visible:
			head.material_override = _material(PASSENGER_COLORS[index % PASSENGER_COLORS.size()])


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


func _look() -> Dictionary:
	return STYLE_LOOK.get(_style, STYLE_LOOK["coach"])


func _build_shell() -> void:
	var look := _look()
	var half_w := _width * 0.5
	var half_l := _length * 0.5
	_box(Vector3(_width - 0.1, 0.06, _length - 0.6), Vector3(0.0, 0.06, 0.0), look["floor"])
	_box(Vector3(_width - 0.1, 0.05, _length - 0.6), Vector3(0.0, _height - 0.1, 0.0), look["ceiling"])
	for side in [-1.0, 1.0]:
		_box(Vector3(0.05, 0.85, _length - 0.8), Vector3(side * (half_w - 0.12), 0.5, 0.0), look["wall"])
		_box(Vector3(0.05, 0.6, _length - 0.8), Vector3(side * (half_w - 0.12), _height - 0.6, 0.0), look["ceiling"])
	if _style == "van":
		_box(Vector3(_width - 0.2, 0.02, 0.9), Vector3(0.0, _height - 0.11, -half_l + 2.2), Color(0.92, 0.92, 0.9))
	_box(Vector3(_width - 0.2, 0.05, 0.04), Vector3(0.0, 0.92, half_l - 0.3), look["wall"])


func _build_dashboard() -> void:
	var look := _look()
	var top := 1.25
	if _style == "leather":
		_box(Vector3(_width - 0.2, 0.45, 0.55), Vector3(0.0, top, _front + 0.15), look["dash"])
		_box(Vector3(0.5, 0.36, 0.05), Vector3(0.0, top + 0.1, _front - 0.14), Color(0.05, 0.05, 0.06))
		_box(Vector3(0.36, 0.7, 0.45), Vector3(0.0, 0.7, _front + 1.45), Color(0.2, 0.18, 0.16))
	elif _style == "pickup":
		_box(Vector3(_width - 0.15, 0.4, 0.55), Vector3(0.0, top, _front + 0.15), look["dash"])
		_box(Vector3(_width - 0.2, 0.04, 0.12), Vector3(0.0, top + 0.22, _front + 0.2), Color(0.55, 0.55, 0.58))
	else:
		_box(Vector3(_width - 0.2, 0.5, 0.5), Vector3(0.0, top, _front + 0.15), look["dash"])
		_box(Vector3(0.6, 0.2, 0.25), Vector3(0.0, top + 0.2, _front - 0.02), Color(0.08, 0.08, 0.09))
	_steering = Node3D.new()
	_steering.position = Vector3(-0.42, top + 0.45, _front + 0.35)
	add_child(_steering)
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.1
	torus.outer_radius = 0.2
	wheel.mesh = torus
	wheel.material_override = _material(Color(0.08, 0.08, 0.08))
	_steering.add_child(wheel)
	_box(Vector3(0.07, 0.4, 0.07), Vector3(-0.42, top + 0.25, _front + 0.2), Color(0.2, 0.2, 0.22))
	_speed_needle = _gauge(Vector3(-0.05, top + 0.22, _front - 0.02), Color(0.95, 0.95, 0.95))
	_fuel_needle = _gauge(Vector3(0.28, top + 0.22, _front - 0.02), Color(0.95, 0.85, 0.3))
	_health_needle = _gauge(Vector3(0.6, top + 0.22, _front - 0.02), Color(0.5, 0.85, 0.95))


func _gauge(pos: Vector3, face_color: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	var disc := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.13
	cylinder.bottom_radius = 0.13
	cylinder.height = 0.02
	disc.mesh = cylinder
	disc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	disc.material_override = _material(face_color)
	pivot.add_child(disc)
	var holder := Node3D.new()
	var needle := MeshInstance3D.new()
	var needle_box := BoxMesh.new()
	needle_box.size = Vector3(0.02, 0.11, 0.02)
	needle.mesh = needle_box
	needle.position = Vector3(0.0, 0.055, -0.02)
	needle.material_override = _material(Color(0.9, 0.1, 0.1))
	holder.add_child(needle)
	pivot.add_child(holder)
	return holder


func _seat_positions(capacity: int) -> Array:
	var result: Array = []
	var front := _front
	if _style == "leather":
		result = [Vector3(-0.42, 0.5, front + 1.7), Vector3(0.42, 0.5, front + 1.7), Vector3(-0.42, 0.5, front + 2.9), Vector3(0.42, 0.5, front + 2.9), Vector3(-0.62, 0.5, front + 4.1), Vector3(0.0, 0.5, front + 4.1), Vector3(0.62, 0.5, front + 4.1)]
	elif _style == "pickup":
		result = [Vector3(-0.42, 0.5, front + 1.0), Vector3(0.42, 0.5, front + 1.0), Vector3(-0.62, 0.5, front + 2.4), Vector3(0.0, 0.5, front + 2.4), Vector3(0.62, 0.5, front + 2.4)]
	else:
		var columns: Array = [-0.7, 0.0, 0.7]
		var start := -_length * 0.5 + 2.0
		var step := 0.75
		if _style == "minibus":
			columns = [-0.6, -0.15, 0.5]
			start = -_length * 0.5 + 2.2
			step = 0.8
		elif _style == "coach":
			columns = [-0.85, -0.4, 0.4, 0.85]
			start = -_length * 0.5 + 2.2
			step = 0.75
		var index := 0
		while index < capacity:
			var row := index / columns.size()
			var column := index % columns.size()
			result.append(Vector3(float(columns[column]), 0.5, start + row * step))
			index += 1
	return result.slice(0, capacity)


func _build_seats(capacity: int) -> void:
	var look := _look()
	for pos in _seat_positions(capacity):
		var base_pos: Vector3 = pos
		_box(Vector3(0.42, 0.12, 0.42), base_pos, look["seat"])
		_box(Vector3(0.42, 0.5, 0.08), base_pos + Vector3(0.0, 0.3, -0.25), look["seat"])
		var head := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.13
		sphere.height = 0.26
		head.mesh = sphere
		head.position = base_pos + Vector3(0.0, 0.75, -0.25)
		head.visible = false
		add_child(head)
		_seats.append({"head": head})


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	add_child(mesh_instance)
	return mesh_instance


func _material(color: Color) -> StandardMaterial3D:
	var key := "%s" % color
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_materials[key] = material
	return _materials[key]
