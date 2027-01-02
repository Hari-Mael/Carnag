class_name TricycleCockpit
extends Cockpit

const EYE := Vector3(0.0, 1.42, 0.78)
const LOOK := Vector3(0.0, -0.5, -1.6)
const HANDLEBAR := Vector3(0.0, 0.98, 0.17)
const GRIP_SPAN := 0.29
const STEERING_YAW_DEGREES := 28.0
const HALF_WIDTH := 0.66
const OCCUPANT_SCALE := 0.82
const SEATS := [Vector3(-0.39, 0.55, 1.5), Vector3(0.39, 0.55, 1.5), Vector3(0.0, 0.55, 1.52)]

var handlebar: Node3D
var soft_top := false
var paint: StandardMaterial3D
var trim: StandardMaterial3D
var roof: StandardMaterial3D
var liner: StandardMaterial3D
var vinyl: StandardMaterial3D
var rubber: StandardMaterial3D
var steel: StandardMaterial3D
var glass: StandardMaterial3D


func _init(owner: BusInterior, front: float, vehicle_id: String) -> void:
	super(owner, front)
	soft_top = vehicle_id == "bajaj"
	var base: Color = VehicleBuilder.SPECS[vehicle_id]["base"]
	paint = WorldKit.flat(base.darkened(0.14), 0.55)
	trim = WorldKit.flat(Color("f1efe6") if soft_top else Color("17181c"), 0.35)
	roof = WorldKit.flat(Color("c9b98f") if soft_top else base, 0.75 if soft_top else 0.3)
	liner = WorldKit.flat(Color("a9966b") if soft_top else Color("3a3b40"), 0.95)
	vinyl = WorldKit.flat(Color("7c2424") if soft_top else Color("2b2c31"), 0.5)
	rubber = WorldKit.flat(Color("151619"), 0.85)
	steel = WorldKit.flat(Color("8d929b"), 0.3)
	glass = WorldKit.flat(Color("8fb4cc"), 0.05)


func eye() -> Vector3:
	return EYE


func look() -> Vector3:
	return LOOK


func steer(steer_input: float) -> void:
	handlebar.rotation_degrees = Vector3(0.0, -steer_input * STEERING_YAW_DEGREES, 0.0)


func build() -> void:
	_build_front()
	_build_windscreen()
	_build_instruments()
	_build_handlebar()
	_build_floor()
	_build_roof()
	_build_sides()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.45, 0.55)
	lamp.light_energy = 0.7
	lamp.omni_range = 2.2
	root.add_child(lamp)


func _build_front() -> void:
	var nose: Array = []
	for section in [Vector3(-0.22, 1.05, 0.62), Vector3(-0.36, 1.0, 0.54), Vector3(-0.52, 0.86, 0.34), Vector3(-0.62, 0.66, 0.22)]:
		var row: Array = []
		for step in range(11):
			var across := lerpf(-1.0, 1.0, step / 10.0)
			row.append(Vector3(across * section.z, section.y - pow(absf(across), 3.0) * 0.07, section.x))
		nose.append(row)
	_sheet(nose, paint)
	_box(Vector3(HALF_WIDTH * 1.9, 0.5, 0.05), Vector3(0.0, 0.76, -0.23), paint)
	_box(Vector3(HALF_WIDTH * 1.7, 0.2, 0.012), Vector3(0.0, 0.84, -0.2), rubber)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.24, 0.16, 0.1), Vector3(side * 0.4, 0.82, -0.17), trim)
		_box(Vector3(0.19, 0.006, 0.008), Vector3(side * 0.4, 0.85, -0.116), rubber)
		_disc(0.016, 0.012, Vector3(side * 0.47, 0.8, -0.115), steel)


func _build_windscreen() -> void:
	var corners := [Vector3(-0.6, 1.06, -0.23), Vector3(-0.56, 1.66, -0.12), Vector3(0.56, 1.66, -0.12), Vector3(0.6, 1.06, -0.23)]
	for index in range(4):
		_bar(corners[index], corners[(index + 1) % 4], 0.022, rubber)
		_bar(corners[index] + Vector3(0.0, 0.0, -0.012), corners[(index + 1) % 4] + Vector3(0.0, 0.0, -0.012), 0.028, paint)
	_bar(Vector3(0.02, 1.085, -0.2), Vector3(0.22, 1.34, -0.155), 0.006, rubber)
	_bar(Vector3(0.14, 1.27, -0.165), Vector3(0.31, 1.4, -0.145), 0.01, rubber)
	_box(Vector3(0.18, 0.055, 0.025), Vector3(0.0, 1.575, -0.1), rubber)
	_box(Vector3(0.16, 0.04, 0.006), Vector3(0.0, 1.575, -0.085), glass)
	_bar(Vector3(0.0, 1.6, -0.11), Vector3(0.0, 1.65, -0.12), 0.007, rubber)
	for side in [-1.0, 1.0]:
		_bar(Vector3(side * 0.61, 1.12, -0.22), Vector3(side * 0.74, 1.24, -0.2), 0.011, rubber)
		_disc(0.072, 0.035, Vector3(side * 0.76, 1.27, -0.2), rubber)
		_disc(0.058, 0.006, Vector3(side * 0.76, 1.27, -0.18), glass)


func _build_instruments() -> void:
	var centre := Vector3(0.0, 1.005, -0.13)
	_box(Vector3(0.34, 0.15, 0.06), centre + Vector3(0.0, -0.01, -0.035), trim)
	host._speed_needle = _gauge(centre, Color("f4f6fa"), 0.072)
	host._fuel_needle = _gauge(centre + Vector3(-0.118, -0.018, 0.0), Color("ffc40c"), 0.034)
	host._health_needle = _gauge(centre + Vector3(0.118, -0.018, 0.0), Color("7fd4ff"), 0.034)
	_box(Vector3(0.062, 0.026, 0.004), centre + Vector3(0.0, -0.035, 0.024), rubber)
	speed_label = _label("0", centre + Vector3(0.0, -0.035, 0.028), 0.022, Color.WHITE)
	for lamp in [[-0.13, "38d66b"], [-0.105, "ffb020"], [0.105, "3b8bff"], [0.13, "ff4d4d"]]:
		_disc(0.008, 0.008, centre + Vector3(lamp[0], 0.048, 0.0), WorldKit.flat(Color(String(lamp[1])), 0.2))


func _build_handlebar() -> void:
	handlebar = Node3D.new()
	handlebar.position = HANDLEBAR
	root.add_child(handlebar)
	_bar(HANDLEBAR + Vector3(0.0, -0.04, -0.02), Vector3(0.0, 0.62, -0.08), 0.035, rubber)
	var skin := WorldKit.flat(Color("8a5a3c"), 0.7)
	var sleeve := WorldKit.flat(Color("2f4f6f"), 0.95)
	WorldKit.box(handlebar, Vector3(0.14, 0.055, 0.09), Vector3(0.0, -0.005, 0.0), paint)
	WorldKit.cylinder(handlebar, 0.028, 0.028, 0.012, Vector3(0.0, 0.028, 0.0), steel)
	for side in [-1.0, 1.0]:
		var bend := Vector3(side * 0.15, 0.03, -0.01)
		var grip := Vector3(side * GRIP_SPAN, 0.025, 0.045)
		host._rod(handlebar, Vector3(side * 0.04, 0.0, 0.0), bend, 0.016, steel)
		host._rod(handlebar, bend, grip, 0.016, steel)
		var outer := grip + Vector3(side * 0.085, 0.0, 0.018)
		host._rod(handlebar, grip, outer, 0.025, rubber)
		WorldKit.box(handlebar, Vector3(0.05, 0.045, 0.045), grip + Vector3(-side * 0.025, 0.0, -0.006), rubber)
		WorldKit.box(handlebar, Vector3(0.014, 0.014, 0.008), grip + Vector3(-side * 0.025, 0.012, 0.018), WorldKit.flat(Color("ff4d4d") if side > 0.0 else Color("ffc40c"), 0.3))
		host._rod(handlebar, grip + Vector3(-side * 0.02, -0.01, -0.035), outer + Vector3(0.0, -0.012, -0.06), 0.008, steel)
		var palm := grip.lerp(outer, 0.5)
		host._rod(handlebar, palm + Vector3(-0.025, 0.012, 0.0), palm + Vector3(0.025, 0.012, 0.0), 0.027, skin)
		for finger in range(4):
			var knuckle := palm + Vector3(-0.03 + finger * 0.02, 0.028, -0.008)
			host._rod(handlebar, knuckle, knuckle + Vector3(0.0, -0.022, -0.03), 0.008, skin)
		var wrist := palm + Vector3(side * 0.012, 0.028, 0.075)
		host._rod(handlebar, palm, wrist, 0.023, skin)
		host._rod(handlebar, wrist, palm + Vector3(side * 0.07, -0.02, 0.33), 0.036, sleeve)


func _build_floor() -> void:
	_box(Vector3(HALF_WIDTH * 2.0, 0.06, 2.1), Vector3(0.0, 0.24, 0.85), rubber)
	for index in range(9):
		_box(Vector3(HALF_WIDTH * 1.8, 0.008, 0.015), Vector3(0.0, 0.275, -0.05 + index * 0.1), steel)
	_box(Vector3(0.32, 0.1, 0.36), Vector3(0.0, 0.6, 0.9), vinyl)
	_box(Vector3(0.26, 0.34, 0.22), Vector3(0.0, 0.4, 0.92), trim)
	_box(Vector3(0.09, 0.025, 0.14), Vector3(0.22, 0.31, 0.15), steel, Vector3(25.0, 0.0, 0.0))
	_bar(Vector3(-0.2, 0.27, 0.35), Vector3(-0.22, 0.62, 0.46), 0.014, steel)
	WorldKit.sphere(root, 0.032, 0.064, Vector3(-0.22, 0.65, 0.465), rubber)


func _build_roof() -> void:
	_box(Vector3(HALF_WIDTH * 2.04, 0.035, 2.05), Vector3(0.0, 1.735, 0.86), liner)
	_box(Vector3(HALF_WIDTH * 2.12, 0.045, 2.1), Vector3(0.0, 1.775, 0.86), roof)
	for z in [-0.12, 0.55, 1.25, 1.85]:
		_bar(Vector3(-HALF_WIDTH, 1.7, z), Vector3(HALF_WIDTH, 1.7, z), 0.017, steel if soft_top else rubber)
	if soft_top:
		for index in range(11):
			_box(Vector3(0.09, 0.07, 0.012), Vector3(-0.55 + index * 0.11, 1.68, -0.1), roof)


func _build_sides() -> void:
	for side in [-1.0, 1.0]:
		var x: float = side * HALF_WIDTH
		_bar(Vector3(side * 0.6, 1.06, -0.23), Vector3(x, 0.5, -0.18), 0.026, paint)
		_bar(Vector3(x, 1.7, 0.55), Vector3(x, 0.27, 0.55), 0.022, steel if soft_top else paint)
		_bar(Vector3(x, 1.7, 1.85), Vector3(x, 0.95, 1.85), 0.028, paint)
		_bar(Vector3(x, 1.7, -0.12), Vector3(x, 1.7, 1.85), 0.022, steel if soft_top else paint)
		_box(Vector3(0.05, 0.62, 0.9), Vector3(x + side * 0.02, 0.62, 1.44), paint)
		_bar(Vector3(x, 0.95, 0.99), Vector3(x, 0.95, 1.85), 0.022, trim)
		if soft_top:
			_bar(Vector3(x, 1.65, 0.62), Vector3(x, 1.65, 1.78), 0.045, roof)
			_bar(Vector3(x, 0.72, -0.15), Vector3(x, 0.72, 0.5), 0.016, steel)
		else:
			_box(Vector3(0.04, 0.46, 0.74), Vector3(x + side * 0.02, 0.5, 0.17), paint)
			_bar(Vector3(x, 0.74, -0.2), Vector3(x, 0.74, 0.54), 0.018, trim)
	_bar(Vector3(-HALF_WIDTH, 0.92, 1.07), Vector3(HALF_WIDTH, 0.92, 1.07), 0.022, steel)
	_box(Vector3(HALF_WIDTH * 2.0, 0.34, 0.03), Vector3(0.0, 0.46, 1.08), trim)
	_box(Vector3(HALF_WIDTH * 1.9, 0.14, 0.4), Vector3(0.0, 0.45, 1.56), vinyl)
	_box(Vector3(HALF_WIDTH * 1.9, 0.5, 0.09), Vector3(0.0, 0.78, 1.79), vinyl, Vector3(8.0, 0.0, 0.0))
	for index in range(7):
		_box(Vector3(0.008, 0.46, 0.006), Vector3(-0.48 + index * 0.16, 0.78, 1.735), trim, Vector3(8.0, 0.0, 0.0))
	_box(Vector3(HALF_WIDTH * 2.0, 0.34, 0.05), Vector3(0.0, 0.9, 1.9), paint)
	_box(Vector3(HALF_WIDTH * 2.0, 0.2, 0.035), Vector3(0.0, 1.17, 1.9), roof)
	_box(Vector3(HALF_WIDTH * 2.0, 0.14, 0.035), Vector3(0.0, 1.65, 1.9), roof)
	for side in [-1.0, 1.0]:
		_box(Vector3(0.36, 0.31, 0.035), Vector3(side * 0.48, 1.425, 1.9), roof)
		_bar(Vector3(side * 0.3, 1.27, 1.88), Vector3(side * 0.3, 1.58, 1.88), 0.012, rubber)
	for z in [1.27, 1.58]:
		_bar(Vector3(-0.3, z, 1.88), Vector3(0.3, z, 1.88), 0.012, rubber)


func build_seats(count: int) -> Array:
	var seats: Array = []
	for index in range(mini(count, SEATS.size())):
		var spot: Vector3 = SEATS[index]
		var body := People.spawn(root, index * 5 + 2, "sit")
		body.position = spot
		body.rotation_degrees.y = 180.0
		body.scale = Vector3.ONE * OCCUPANT_SCALE
		body.visible = false
		seats.append({"body": body})
	return seats
