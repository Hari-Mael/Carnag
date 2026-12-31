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


func eye_position() -> Vector3:
	return Vector3(-0.42, 2.05, _front + 1.65)


func _leather(color: Color) -> StandardMaterial3D:
	return WorldKit.flat(color, 0.55)


func _solid(size: Vector3, pos: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return WorldKit.box(self, size, pos, material, rotation)


func _build_shell() -> void:
	var look := _look()
	var half_w := _width * 0.5
	var half_l := _length * 0.5
	var trim := _leather(Color("2b2c30"))
	_solid(Vector3(_width - 0.1, 0.06, _length - 0.6), Vector3(0.0, 0.06, 0.0), WorldKit.textured("asphalt", Color("34343a"), 1.0))
	_solid(Vector3(_width - 0.1, 0.05, _length - 1.6), Vector3(0.0, 2.72, 0.5), _leather(look["ceiling"]))
	for side in [-1.0, 1.0]:
		var wall_x: float = side * (half_w - 0.1)
		_solid(Vector3(0.07, 1.25, _length - 0.8), Vector3(wall_x, 0.7, 0.0), _leather(look["wall"]))
		_solid(Vector3(0.09, 0.09, _length - 0.8), Vector3(wall_x, 1.36, 0.0), trim)
		_solid(Vector3(0.07, 0.28, _length - 0.8), Vector3(wall_x, 2.58, 0.0), _leather(look["ceiling"]))
		_solid(Vector3(0.08, 1.5, 0.1), Vector3(wall_x * 0.98, 2.0, _front - 0.12), trim, Vector3(24.0, 0.0, 0.0))
		for pillar in range(1, int(_length / 1.3)):
			_solid(Vector3(0.08, 1.2, 0.09), Vector3(wall_x, 1.96, _front + pillar * 1.3), trim)
		_solid(Vector3(0.04, 0.14, 0.24), Vector3(wall_x - side * 0.02, 1.62, _front + 0.25), WorldKit.flat(Color("17181b"), 0.2))
	_solid(Vector3(_width - 0.15, 0.14, 0.14), Vector3(0.0, 2.7, _front + 0.2), trim)
	_solid(Vector3(0.34, 0.11, 0.05), Vector3(0.1, 2.52, _front + 0.3), WorldKit.flat(Color("17181b"), 0.3))
	_solid(Vector3(0.3, 0.08, 0.01), Vector3(0.1, 2.52, _front + 0.33), WorldKit.flat(Color("8fb7d6"), 0.05))
	_solid(Vector3(_width - 0.2, 1.2, 0.05), Vector3(0.0, 0.7, half_l - 0.3), _leather(look["wall"]))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.45, _front + 1.3)
	lamp.light_energy = 0.5
	lamp.omni_range = 3.5
	add_child(lamp)


func _build_dashboard() -> void:
	var look := _look()
	var top := 1.28
	var shell := _leather(look["dash"])
	var black := WorldKit.flat(Color("101114"), 0.25)
	var chrome := WorldKit.flat(Color("c4c8cf"), 0.15)
	_solid(Vector3(_width - 0.2, 0.42, 0.5), Vector3(0.0, top - 0.1, _front + 0.05), shell)
	WorldKit.cylinder(self, 0.11, 0.11, _width - 0.2, Vector3(0.0, top + 0.09, _front + 0.3), shell, Vector3(0, 0, 90))
	_solid(Vector3(_width - 0.22, 0.025, 0.02), Vector3(0.0, top - 0.02, _front + 0.315), chrome)
	_solid(Vector3(0.82, 0.24, 0.05), Vector3(-0.42, top + 0.27, _front + 0.2), black, Vector3(-8, 0, 0))
	WorldKit.cylinder(self, 0.07, 0.07, 0.86, Vector3(-0.42, top + 0.4, _front + 0.2), shell, Vector3(0, 0, 90))
	_speed_needle = _gauge(Vector3(-0.66, top + 0.27, _front + 0.245), Color("e8ecf4"))
	_fuel_needle = _gauge(Vector3(-0.42, top + 0.27, _front + 0.245), Color("ffc233"))
	_health_needle = _gauge(Vector3(-0.18, top + 0.27, _front + 0.245), Color("35b8ff"))
	_solid(Vector3(0.36, 0.23, 0.04), Vector3(0.27, top + 0.16, _front + 0.34), black, Vector3(-10, 0, 0))
	_solid(Vector3(0.31, 0.18, 0.01), Vector3(0.27, top + 0.16, _front + 0.365), WorldKit.flat(Color("2e7fd0"), 0.1), Vector3(-10, 0, 0))
	for x in [-0.95, 0.62, 0.95]:
		for slat in range(3):
			_solid(Vector3(0.18, 0.012, 0.01), Vector3(x * _width / 2.2, top - 0.1 - slat * 0.035, _front + 0.31), chrome)
	_steering = Node3D.new()
	_steering.position = Vector3(-0.42, top + 0.02, _front + 0.62)
	add_child(_steering)
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.2
	wheel.outer_radius = 0.255
	wheel.rings = 48
	WorldKit.add(_steering, wheel, Vector3.ZERO, _leather(Color("151619")))
	for angle in [0.0, 130.0, 230.0]:
		var spoke := Vector3(0, 0, 0.11).rotated(Vector3.UP, deg_to_rad(angle + 90.0))
		WorldKit.box(_steering, Vector3(0.055, 0.025, 0.23), spoke, black, Vector3(0, angle + 90.0, 0))
	WorldKit.cylinder(_steering, 0.075, 0.065, 0.05, Vector3.ZERO, shell)
	WorldKit.cylinder(self, 0.045, 0.045, 0.45, Vector3(-0.42, top - 0.08, _front + 0.45), black, Vector3(55, 0, 0))
	WorldKit.cylinder(self, 0.02, 0.015, 0.5, Vector3(0.05, 1.0, _front + 0.75), chrome, Vector3(-15, 0, 0))
	WorldKit.sphere(self, 0.055, 0.11, Vector3(0.05, 1.25, _front + 0.68), black)


func _gauge(pos: Vector3, accent: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	var chrome := WorldKit.flat(Color("aeb4bd"), 0.15)
	WorldKit.cylinder(pivot, 0.098, 0.098, 0.016, Vector3.ZERO, chrome, Vector3(90, 0, 0))
	WorldKit.cylinder(pivot, 0.086, 0.086, 0.02, Vector3(0.0, 0.0, 0.002), WorldKit.flat(Color("0b0c0f"), 0.3), Vector3(90, 0, 0))
	for tick in range(10):
		var angle := deg_to_rad(-GAUGE_SWEEP_DEGREES * 0.5 + tick * GAUGE_SWEEP_DEGREES / 9.0)
		var offset := Vector3(sin(angle) * 0.07, cos(angle) * 0.07, 0.013)
		WorldKit.box(pivot, Vector3(0.006, 0.02, 0.002), offset, _material(accent), Vector3(0, 0, -rad_to_deg(angle)))
	var holder := Node3D.new()
	var needle := MeshInstance3D.new()
	var needle_box := BoxMesh.new()
	needle_box.size = Vector3(0.012, 0.075, 0.01)
	needle.mesh = needle_box
	needle.position = Vector3(0.0, 0.032, 0.018)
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
	for pos in _seat_positions(capacity):
		var base_pos: Vector3 = pos
		WorldKit.model(self, "car_front_seat", Vector3(base_pos.x, 0.09, base_pos.z), 1.25, 180.0, 40.0).scale = Vector3(0.75, 1.0, 0.9)
		var head := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.13
		sphere.height = 0.28
		head.mesh = sphere
		head.position = base_pos + Vector3(0.0, 0.95, -0.02)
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
