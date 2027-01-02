class_name BusInterior
extends Node3D

const CABINS_PATH := "res://data/vehicle_cabins.json"
const DASH_TOP := 1.42
const WHEEL_DEPTH := 0.7
const DRIVER_X := -0.42
const SPEED_MAX_KMH := 120.0
const GAUGE_SWEEP_DEGREES := 270.0
const STEERING_MAX_DEGREES := 120.0
const PASSENGER_SEAT_HEIGHT := 0.5
const DRIVER_CLEARANCE := 2.35
const STYLES := {
	"mercedes-sprinter": "van",
	"renault-master": "van",
	"mazda-tct": "minibus",
	"hyundai-county": "coach",
	"mazda-bt50": "pickup",
	"kia-carnival": "leather",
	"chevrolet-camaro-noire": "coupe",
	"chevrolet-camaro-jaune": "coupe",
	"chevrolet-camaro-turquoise": "coupe",
	"chevrolet-camaro-grise": "coupe",
	"chevrolet-camaro-blanche": "coupe",
	"chevrolet-camaro-bleue": "coupe",
	"chevrolet-camaro-orange": "coupe",
	"tuk-tuk": "tricycle",
	"bajaj": "tricycle",
}
static var _cabins := {}

var _materials: Dictionary = {}
var _seats: Array = []
var _steering: Node3D
var _hands: Node3D
var _speed_needle: Node3D
var _fuel_needle: Node3D
var _health_needle: Node3D
var _style := "van"
var _cabin: Dictionary = {}
var _length := 6.0
var _width := 2.2
var _cockpit: Cockpit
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
	if _cabins.is_empty():
		_cabins = JSON.parse_string(FileAccess.get_file_as_string(CABINS_PATH))
	_cabin = _cabins.get(vehicle_id, _cabins["mercedes-sprinter"])
	_steering = null
	_cockpit = _make_cockpit(vehicle_id)
	if _cockpit != null:
		_cockpit.build()
		_seats = _cockpit.build_seats(capacity)
		return
	_build_shell()
	_build_dashboard()
	_build_seats(capacity)


func update_passengers(occupied: int) -> void:
	for index in range(_seats.size()):
		(_seats[index]["body"] as Node3D).visible = index < occupied


func update_dashboard(speed_kmh: float, fuel_percent: float, health_percent: float) -> void:
	if _speed_needle == null:
		return
	_speed_needle.rotation_degrees = Vector3(0.0, 0.0, _gauge_angle(speed_kmh, SPEED_MAX_KMH))
	if _cockpit != null:
		_cockpit.speed_label.text = str(roundi(speed_kmh))
	_fuel_needle.rotation_degrees = Vector3(0.0, 0.0, _gauge_angle(fuel_percent, 100.0))
	_health_needle.rotation_degrees = Vector3(0.0, 0.0, _gauge_angle(health_percent, 100.0))


func update_steering(steer_input: float) -> void:
	if _cockpit != null:
		_cockpit.steer(steer_input)
		return
	if _steering != null:
		_steering.rotation_degrees = Vector3(70.0, 0.0, -steer_input * STEERING_MAX_DEGREES)
		_hands.rotation_degrees = Vector3(70.0, 0.0, -steer_input * STEERING_MAX_DEGREES * 0.3)


func _make_cockpit(vehicle_id: String) -> Cockpit:
	match _style:
		"coupe":
			return CamaroCockpit.new(self, _front, vehicle_id)
		"tricycle":
			return TricycleCockpit.new(self, _front, vehicle_id)
	return null


func seat_count() -> int:
	return _seats.size()


func _gauge_angle(value: float, max_value: float) -> float:
	var ratio := clampf(value / max_value, 0.0, 1.0)
	return -GAUGE_SWEEP_DEGREES * 0.5 + ratio * GAUGE_SWEEP_DEGREES


func eye_position() -> Vector3:
	if _cockpit != null:
		return _cockpit.eye() + _cockpit.root.position
	return Vector3(DRIVER_X, 1.98, _front + 1.55)


func look_offset() -> Vector3:
	if _cockpit != null:
		return _cockpit.look()
	return Vector3(0.1, -0.72, -4.0)


func _color(key: String) -> Color:
	return Color(String(_cabin[key]))


func _paint(key: String, roughness: float = 0.6) -> StandardMaterial3D:
	return WorldKit.flat(_color(key), roughness)


func _dark() -> StandardMaterial3D:
	return WorldKit.flat(Color("0e0f12"), 0.25)


func _chrome() -> StandardMaterial3D:
	return WorldKit.flat(Color("c4c8cf"), 0.15)


func _solid(size: Vector3, pos: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return WorldKit.box(self, size, pos, material, rotation)


func _rod(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = from.distance_to(to) + radius * 2.0
	capsule.radial_segments = 12
	capsule.rings = 4
	var instance := WorldKit.add(parent, capsule, (from + to) * 0.5, material)
	instance.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized()))
	return instance


func _extrude(profile: PackedVector2Array, x_from: float, x_to: float, material: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(profile.size() - 1):
		var a := profile[index]
		var b := profile[index + 1]
		var edge := b - a
		var normal := Vector3(0.0, edge.x, -edge.y).normalized()
		var corners := [
			Vector3(x_from, a.y, _front + a.x), Vector3(x_from, b.y, _front + b.x), Vector3(x_to, a.y, _front + a.x),
			Vector3(x_from, b.y, _front + b.x), Vector3(x_to, b.y, _front + b.x), Vector3(x_to, a.y, _front + a.x),
		]
		for corner in corners:
			surface.set_normal(normal)
			surface.add_vertex(corner)
	var sheet := material.duplicate() as StandardMaterial3D
	sheet.cull_mode = BaseMaterial3D.CULL_DISABLED
	var instance := MeshInstance3D.new()
	instance.mesh = surface.commit()
	instance.material_override = sheet
	add_child(instance)


func _build_shell() -> void:
	var half_w := _width * 0.5
	var half_l := _length * 0.5
	var trim := WorldKit.flat(Color("1d1e21"), 0.7)
	var wall := _paint("wall")
	var ceiling := _paint("ceiling", 0.9)
	_solid(Vector3(_width - 0.1, 0.06, _length - 0.6), Vector3(0.0, 0.06, 0.0), WorldKit.flat(Color("26262a"), 0.95))
	_solid(Vector3(_width - 0.1, 0.05, _length - 1.6), Vector3(0.0, 2.72, 0.5), ceiling)
	for side in [-1.0, 1.0]:
		var wall_x: float = side * (half_w - 0.08)
		_solid(Vector3(0.07, 1.25, _length - 0.8), Vector3(wall_x, 0.72, 0.0), wall)
		_rod(self, Vector3(wall_x, 1.38, _front + 0.3), Vector3(wall_x, 1.38, half_l - 0.4), 0.035, trim)
		_solid(Vector3(0.07, 0.26, _length - 0.8), Vector3(wall_x, 2.59, 0.0), ceiling)
		_rod(self, Vector3(wall_x, DASH_TOP, _front + 0.06), Vector3(side * (half_w - 0.17), 2.58, _front + 0.5), 0.045, trim)
		for pillar in range(1, int(_length / 1.35)):
			_rod(self, Vector3(wall_x, 1.38, _front + pillar * 1.35), Vector3(wall_x, 2.5, _front + pillar * 1.35), 0.035, trim)
		_rod(self, Vector3(side * (half_w - 0.1), 1.3, _front + 0.75), Vector3(side * (half_w - 0.1), 1.3, _front + 0.95), 0.025, _chrome())
		var mirror := Vector3(side * (half_w + 0.16), 1.68, _front + 0.22)
		_rod(self, Vector3(wall_x, 1.55, _front + 0.2), mirror, 0.015, trim)
		_solid(Vector3(0.14, 0.3, 0.07), mirror, trim, Vector3(0.0, -side * 14.0, 0.0))
		_solid(Vector3(0.11, 0.26, 0.01), mirror + Vector3(0.0, 0.0, 0.04), WorldKit.flat(Color("9fc0d8"), 0.05), Vector3(0.0, -side * 14.0, 0.0))
		_solid(Vector3(0.42, 0.03, 0.17), Vector3(side * 0.46, 2.6, _front + 0.62), ceiling, Vector3(14.0, 0.0, 0.0))
		_rod(self, Vector3(side * 0.1 - 0.5, DASH_TOP + 0.04, _front + 0.03), Vector3(side * 0.1 + 0.05, DASH_TOP + 0.09, _front + 0.03), 0.009, _dark())
	_solid(Vector3(_width - 0.12, 0.16, 0.16), Vector3(0.0, 2.68, _front + 0.45), ceiling)
	_solid(Vector3(0.28, 0.09, 0.04), Vector3(0.05, 2.46, _front + 0.52), _dark())
	_solid(Vector3(0.25, 0.065, 0.01), Vector3(0.05, 2.46, _front + 0.545), WorldKit.flat(Color("8fb7d6"), 0.05))
	_solid(Vector3(_width - 0.2, 1.2, 0.05), Vector3(0.0, 0.7, half_l - 0.3), wall)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.35, _front + 1.2)
	lamp.light_energy = 0.55
	lamp.omni_range = 3.2
	add_child(lamp)


func _build_dashboard() -> void:
	var left := -_width * 0.5 + 0.1
	var right := _width * 0.5 - 0.1
	var round_top: Array = _cabin["extras"]
	_extrude(PackedVector2Array([Vector2(0.0, DASH_TOP - 0.04), Vector2(0.14, DASH_TOP), Vector2(0.3, DASH_TOP - 0.01), Vector2(0.39, DASH_TOP - 0.07), Vector2(0.41, DASH_TOP - 0.16)]), left, right, _paint("upper"))
	_extrude(PackedVector2Array([Vector2(0.41, DASH_TOP - 0.16), Vector2(0.37, DASH_TOP - 0.36), Vector2(0.25, DASH_TOP - 0.48), Vector2(0.2, 0.5)]), left, right, _paint("lower", 0.7))
	_rod(self, Vector3(left, DASH_TOP - 0.165, _front + 0.41), Vector3(right, DASH_TOP - 0.165, _front + 0.41), 0.009, _paint("accent", 0.2))
	if round_top.has("stitching"):
		var x := left + 0.04
		while x < right:
			_solid(Vector3(0.022, 0.004, 0.004), Vector3(x, DASH_TOP - 0.066, _front + 0.391), WorldKit.flat(Color("d9c9a6"), 0.8))
			x += 0.04
	_build_vents()
	_build_cluster()
	_build_screen()
	_build_wheel()
	_build_shifter()
	_build_extras()


func _build_vents() -> void:
	var kind := String(_cabin["vents"])
	for x in [-_width * 0.5 + 0.24, 0.0, 0.2, _width * 0.5 - 0.24]:
		var at := Vector3(x, DASH_TOP - 0.11, _front + 0.41)
		if kind == "round":
			WorldKit.cylinder(self, 0.06, 0.06, 0.025, at, _chrome(), Vector3(90, 0, 0))
			WorldKit.cylinder(self, 0.048, 0.048, 0.03, at, _dark(), Vector3(90, 0, 0))
			for spoke in [0.0, 60.0, 120.0]:
				_solid(Vector3(0.09, 0.008, 0.004), at + Vector3(0, 0, 0.017), _paint("accent", 0.2), Vector3(0, 0, spoke))
		else:
			var size := Vector3(0.12, 0.085, 0.02)
			if kind == "wide":
				size = Vector3(0.18, 0.045, 0.02)
			elif kind == "slot":
				size = Vector3(0.16, 0.065, 0.015)
			_solid(size, at, _dark())
			for slat in [-1, 0, 1]:
				_solid(Vector3(size.x * 0.88, 0.006, 0.006), at + Vector3(0, slat * size.y * 0.28, 0.013), _paint("accent", 0.2))


func _build_cluster() -> void:
	var kind := String(_cabin["cluster"])
	var accent := _color("dial")
	var centre := Vector3(DRIVER_X, DASH_TOP + 0.075, _front + 0.26)
	var width := 0.52 if kind != "panorama" else 0.92
	var offset := Vector3.ZERO if kind != "panorama" else Vector3(0.2, 0.0, 0.0)
	_solid(Vector3(width, 0.19, 0.04), centre + offset + Vector3(0, 0, -0.02), _dark())
	if kind != "panorama":
		_rod(self, centre + Vector3(-0.25, 0.105, 0.0), centre + Vector3(0.25, 0.105, 0.0), 0.028, _paint("upper"))
	var radius := 0.078
	var places: Array = [Vector3(-0.15, 0, 0), Vector3(0.15, 0, 0), Vector3(0.0, -0.045, 0)]
	var radii: Array = [radius, radius, 0.035]
	if kind == "three_small" or kind == "four":
		places = [Vector3(0.0, 0.0, 0), Vector3(-0.16, -0.01, 0), Vector3(0.16, -0.01, 0)]
		radii = [0.085, 0.058, 0.058]
	elif kind == "three_orange":
		radii = [radius, 0.06, 0.06]
		places = [Vector3(0.0, 0.0, 0), Vector3(-0.155, -0.012, 0), Vector3(0.155, -0.012, 0)]
	_speed_needle = _gauge(centre + places[0], accent, radii[0])
	_fuel_needle = _gauge(centre + places[1], accent, radii[1])
	_health_needle = _gauge(centre + places[2], accent, radii[2])
	if kind == "four":
		_gauge(centre + Vector3(0.0, -0.085, 0.01), accent, 0.025)
	if kind == "twin_screen":
		_solid(Vector3(0.11, 0.075, 0.006), centre + Vector3(0, 0.035, 0.003), WorldKit.flat(Color("14324f"), 0.1))
		_text("km/h", centre + Vector3(0, 0.035, 0.009), 30, Color.WHITE)
	if kind == "panorama":
		_map_screen(centre + Vector3(0.48, 0.0, 0.004), Vector2(0.36, 0.165))


func _build_screen() -> void:
	match String(_cabin["screen"]):
		"flush":
			var at := Vector3(0.12, DASH_TOP + 0.005, _front + 0.425)
			_solid(Vector3(0.31, 0.17, 0.025), at, _dark(), Vector3(-8, 0, 0))
			_map_screen(at + Vector3(0, 0, 0.018), Vector2(0.27, 0.14))
		"standing":
			var at := Vector3(0.1, DASH_TOP + 0.11, _front + 0.33)
			_solid(Vector3(0.36, 0.21, 0.02), at, _dark(), Vector3(-5, 0, 0))
			_map_screen(at + Vector3(0, 0, 0.016), Vector2(0.32, 0.175))
		"radio":
			var at := Vector3(0.1, DASH_TOP - 0.23, _front + 0.385)
			_solid(Vector3(0.3, 0.085, 0.04), at, _dark())
			_solid(Vector3(0.11, 0.03, 0.006), at + Vector3(0, 0.012, 0.023), WorldKit.flat(Color("7fbf6a"), 0.2))
			for x in [-0.11, 0.11]:
				WorldKit.cylinder(self, 0.018, 0.018, 0.02, at + Vector3(x, 0, 0.03), _chrome(), Vector3(90, 0, 0))
	for x in [0.03, 0.12, 0.21]:
		WorldKit.cylinder(self, 0.024, 0.024, 0.03, Vector3(x, DASH_TOP - 0.31, _front + 0.39), _chrome(), Vector3(90, 0, 0))


func _map_screen(at: Vector3, size: Vector2) -> void:
	_solid(Vector3(size.x, size.y, 0.004), at, WorldKit.flat(Color("123a5c"), 0.1))
	var line := WorldKit.flat(Color("ffd23f"), 0.3)
	var previous := at + Vector3(-size.x * 0.42, -size.y * 0.3, 0.004)
	for step in range(1, 7):
		var next := at + Vector3(-size.x * 0.42 + size.x * 0.14 * step, -size.y * 0.3 + size.y * (0.1 * step + 0.09 * sin(step * 2.1)), 0.004)
		_rod(self, previous, next, 0.0035, line)
		previous = next
	_text("RN", at + Vector3(-size.x * 0.34, size.y * 0.28, 0.006), 30, Color.WHITE)


func _text(value: String, at: Vector3, font_size: int, color: Color) -> void:
	var label := WorldKit.text(self, value, at, font_size, color)
	label.pixel_size = 0.0008
	label.outline_size = 0


func _build_wheel() -> void:
	var radius := float(_cabin["wheel_radius"])
	var centre := Vector3(DRIVER_X, DASH_TOP - 0.1, _front + WHEEL_DEPTH)
	var leather := WorldKit.flat(Color("17181b"), 0.45)
	var kind := String(_cabin["wheel"])
	_steering = Node3D.new()
	_steering.position = centre
	_steering.rotation_degrees = Vector3(70.0, 0.0, 0.0)
	add_child(_steering)
	var rim := TorusMesh.new()
	rim.inner_radius = radius - (0.022 if kind == "two" or kind == "four" else 0.036)
	rim.outer_radius = radius
	rim.rings = 64
	rim.ring_segments = 16
	WorldKit.add(_steering, rim, Vector3.ZERO, leather)
	var angles: Array = {"three": [0.0, 100.0, -100.0], "two": [90.0, -90.0], "four": [55.0, -55.0, 125.0, -125.0], "kia": [90.0, -90.0, 0.0]}[kind]
	for angle in angles:
		var direction := Vector3(sin(deg_to_rad(angle)), 0.0, cos(deg_to_rad(angle)))
		_rod(_steering, direction * 0.05, direction * (radius - 0.025), 0.018 if kind == "two" or kind == "four" else 0.025, leather)
	WorldKit.cylinder(_steering, radius * 0.34, radius * 0.38, 0.05, Vector3.ZERO, _paint("upper", 0.4))
	WorldKit.cylinder(_steering, 0.024, 0.024, 0.056, Vector3.ZERO, _chrome())
	if kind == "three" or kind == "kia":
		for x in [-1.0, 1.0]:
			WorldKit.box(_steering, Vector3(0.045, 0.012, 0.03), Vector3(x * radius * 0.55, 0.026, 0.0), _paint("accent", 0.2))
	_rod(self, centre + Vector3(0.0, -0.02, -0.04), Vector3(DRIVER_X, DASH_TOP - 0.3, _front + 0.35), 0.04, _dark())
	for x in [-1.0, 1.0]:
		_rod(self, centre + Vector3(x * 0.05, -0.04, -0.1), centre + Vector3(x * 0.2, -0.02, -0.1), 0.011, _dark())
	_build_hands(centre, radius)


func _build_hands(centre: Vector3, radius: float) -> void:
	var skin := WorldKit.flat(Color("8a5a3c"), 0.7)
	var sleeve := WorldKit.flat(Color("2f4f6f"), 0.95)
	_hands = Node3D.new()
	_hands.position = centre
	_hands.rotation_degrees = Vector3(70.0, 0.0, 0.0)
	add_child(_hands)
	for x in [-1.0, 1.0]:
		var grip := Vector3(x * radius * 0.89, 0.012, -radius * 0.42)
		_rod(_hands, grip + Vector3(0.0, 0.0, -0.025), grip + Vector3(0.0, 0.0, 0.035), 0.033, skin)
		for finger in range(4):
			var at := grip + Vector3(0.0, 0.022, -0.03 + finger * 0.022)
			_rod(_hands, at, at + Vector3(-x * 0.042, 0.004, -0.004), 0.01, skin)
		var wrist := grip + Vector3(x * 0.025, 0.04, 0.085)
		_rod(_hands, grip, wrist, 0.028, skin)
		_rod(_hands, wrist, grip + Vector3(x * 0.1, 0.2, 0.3), 0.045, sleeve)


func _build_shifter() -> void:
	var knob := WorldKit.flat(Color("101012"), 0.3)
	var base := Vector3(0.05, 0.1, _front + 0.75)
	match String(_cabin["shifter"]):
		"dash":
			var foot := Vector3(-0.07, DASH_TOP - 0.29, _front + 0.39)
			_solid(Vector3(0.13, 0.13, 0.07), foot, _dark())
			_rod(self, foot, foot + Vector3(0.02, 0.09, 0.09), 0.016, _chrome())
			WorldKit.sphere(self, 0.038, 0.076, foot + Vector3(0.02, 0.1, 0.1), knob)
		"console":
			_solid(Vector3(0.22, 0.75, 0.18), Vector3(0.03, 0.68, _front + 0.42), _paint("lower"))
			_rod(self, Vector3(0.0, 1.07, _front + 0.5), Vector3(0.0, 1.19, _front + 0.6), 0.016, _chrome())
			WorldKit.sphere(self, 0.04, 0.085, Vector3(0.0, 1.21, _front + 0.61), knob)
		"floor_long":
			_rod(self, base, Vector3(-0.02, 1.2, _front + 0.82), 0.014, _chrome())
			WorldKit.sphere(self, 0.045, 0.09, Vector3(-0.022, 1.23, _front + 0.823), knob)
			WorldKit.cylinder(self, 0.04, 0.1, 0.18, Vector3(0.04, 0.55, _front + 0.76), knob)
		"floor_4x4":
			_solid(Vector3(0.28, 0.55, 0.9), Vector3(0.05, 0.42, _front + 0.75), _paint("lower"))
			_rod(self, Vector3(0.03, 0.7, _front + 0.66), Vector3(0.01, 0.98, _front + 0.72), 0.018, _chrome())
			WorldKit.sphere(self, 0.045, 0.09, Vector3(0.01, 1.0, _front + 0.72), knob)
			WorldKit.cylinder(self, 0.05, 0.055, 0.04, Vector3(0.1, 0.72, _front + 0.92), _chrome())
		"rotary":
			_solid(Vector3(0.3, 0.6, 1.0), Vector3(0.05, 0.55, _front + 0.7), _paint("lower"))
			_solid(Vector3(0.24, 0.015, 0.5), Vector3(0.05, 0.86, _front + 0.7), _dark())
			WorldKit.cylinder(self, 0.06, 0.066, 0.045, Vector3(0.05, 0.89, _front + 0.66), _chrome())


func _build_extras() -> void:
	var extras: Array = _cabin["extras"]
	var right := _width * 0.5 - 0.1
	if extras.has("cubbies"):
		for x in [-0.02, 0.36, 0.72]:
			_solid(Vector3(0.28, 0.008, 0.13), Vector3(x, DASH_TOP + 0.004, _front + 0.17), _paint("lower"))
			_solid(Vector3(0.1, 0.01, 0.012), Vector3(x, DASH_TOP + 0.01, _front + 0.23), _paint("accent", 0.3))
	if extras.has("cups"):
		for x in [-0.8, 0.62]:
			WorldKit.cylinder(self, 0.048, 0.048, 0.03, Vector3(x * _width / 2.2, DASH_TOP + 0.008, _front + 0.29), _dark())
	if extras.has("trays"):
		for x in [0.2, 0.62]:
			_solid(Vector3(0.34, 0.035, 0.2), Vector3(x, DASH_TOP + 0.012, _front + 0.18), _paint("lower"))
			_solid(Vector3(0.3, 0.02, 0.16), Vector3(x, DASH_TOP + 0.024, _front + 0.18), _dark())
	if extras.has("clipboard"):
		_solid(Vector3(0.22, 0.17, 0.012), Vector3(0.42, DASH_TOP - 0.03, _front + 0.43), WorldKit.flat(Color("e9e6dc"), 0.9), Vector3(-18, 0, 0))
		_solid(Vector3(0.09, 0.022, 0.016), Vector3(0.42, DASH_TOP + 0.05, _front + 0.41), _chrome())
	if extras.has("switches"):
		for index in range(8):
			var at := Vector3(0.34 + index * 0.055, DASH_TOP - 0.23, _front + 0.39)
			_solid(Vector3(0.035, 0.055, 0.02), at, _dark())
			_solid(Vector3(0.012, 0.008, 0.004), at + Vector3(0, 0.016, 0.012), WorldKit.flat(Color("ffb02e"), 0.3))
	if extras.has("stanchion"):
		var yellow := WorldKit.flat(Color("e8b21c"), 0.35)
		_rod(self, Vector3(right - 0.14, 0.1, _front + 0.95), Vector3(right - 0.14, 2.7, _front + 0.95), 0.024, yellow)
		_rod(self, Vector3(right - 0.14, 1.25, _front + 0.95), Vector3(right - 0.02, 1.25, _front + 0.95), 0.02, yellow)
		WorldKit.cylinder(self, 0.07, 0.07, 0.34, Vector3(right - 0.1, 0.45, _front + 0.55), WorldKit.flat(Color("c4202c"), 0.3))
	if extras.has("engine_hump"):
		_solid(Vector3(0.5, 0.42, 0.95), Vector3(0.22, 0.3, _front + 0.75), WorldKit.flat(Color("2c2d30"), 0.9))
		_rod(self, Vector3(0.0, 0.52, _front + 0.35), Vector3(0.44, 0.52, _front + 0.35), 0.03, _dark())
	if extras.has("handbrake"):
		_rod(self, Vector3(-0.12, 0.35, _front + 1.0), Vector3(-0.12, 0.82, _front + 0.86), 0.018, _dark())
		_rod(self, Vector3(-0.12, 0.79, _front + 0.869), Vector3(-0.12, 0.86, _front + 0.848), 0.027, WorldKit.flat(Color("b3262c"), 0.4))


func _gauge(pos: Vector3, accent: Color, radius: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.scale = Vector3.ONE * (radius / 0.098)
	add_child(pivot)
	WorldKit.cylinder(pivot, 0.098, 0.098, 0.016, Vector3.ZERO, _chrome(), Vector3(90, 0, 0))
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
	needle.material_override = _material(Color(0.95, 0.15, 0.1))
	holder.add_child(needle)
	pivot.add_child(holder)
	return holder


func _seat_positions(capacity: int) -> Array:
	var result: Array = []
	var front := _front
	if _style == "leather":
		result = [Vector3(0.42, 0.5, front + 1.7), Vector3(-0.52, 0.5, front + 2.9), Vector3(0.0, 0.5, front + 2.9), Vector3(0.52, 0.5, front + 2.9), Vector3(-0.62, 0.5, front + 4.1), Vector3(0.0, 0.5, front + 4.1), Vector3(0.62, 0.5, front + 4.1)]
	elif _style == "pickup":
		result = [Vector3(0.42, 0.5, front + 1.3), Vector3(-0.66, 0.5, front + 2.5), Vector3(-0.22, 0.5, front + 2.5), Vector3(0.22, 0.5, front + 2.5), Vector3(0.66, 0.5, front + 2.5)]
	else:
		var columns: Array = [-0.7, 0.0, 0.7]
		var step := 0.75
		if _style == "minibus":
			columns = [-0.6, -0.15, 0.5]
			step = 0.8
		elif _style == "coach":
			columns = [-0.85, -0.4, 0.4, 0.85]
		var start := front + DRIVER_CLEARANCE
		var rows := ceili(float(capacity) / columns.size())
		if rows > 1:
			step = minf(step, (_length * 0.5 - 0.45 - start) / (rows - 1))
		for index in range(capacity):
			result.append(Vector3(float(columns[index % columns.size()]), 0.5, start + (index / columns.size()) * step))
	return result.slice(0, capacity)


func _build_seats(capacity: int) -> void:
	for pos in _seat_positions(capacity):
		var base_pos: Vector3 = pos
		WorldKit.model(self, "car_front_seat", Vector3(base_pos.x, 0.09, base_pos.z), 1.25, 180.0, 40.0).scale = Vector3(0.75, 1.0, 0.9)
		var body := People.spawn(self, _seats.size() * 5 + 1, "sit")
		body.position = base_pos + Vector3(0.0, PASSENGER_SEAT_HEIGHT, 0.05)
		body.rotation_degrees.y = 180.0
		body.visible = false
		_seats.append({"body": body})


func _material(color: Color) -> StandardMaterial3D:
	var key := "%s" % color
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_materials[key] = material
	return _materials[key]
