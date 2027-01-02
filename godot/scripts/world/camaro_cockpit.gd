class_name CamaroCockpit
extends Cockpit

const DRIVER_X := -0.38
const HALF_WIDTH := 0.84
const EYE := Vector3(DRIVER_X, 1.24, 0.74)
const LOOK := Vector3(0.05, -0.5, -1.6)
const OCCUPANT_SCALE := 0.86
const WHEEL_RADIUS := 0.175
const SEATS := [Vector3(0.4, 0.5, 0.98), Vector3(-0.44, 0.52, 1.82), Vector3(0.44, 0.52, 1.82), Vector3(0.0, 0.52, 1.82)]

var paint: StandardMaterial3D
var accent: StandardMaterial3D
var leather: StandardMaterial3D
var suede: StandardMaterial3D
var soft: StandardMaterial3D
var piano: StandardMaterial3D
var chrome: Material
var stripe: StandardMaterial3D
var screen_blue: Material


func _init(owner: BusInterior, front: float, cabin: Dictionary) -> void:
	super(owner, front)
	var yellow_car := String(cabin["accent"]) == "e8b21c"
	paint = WorldKit.flat(Color("e3a300" if yellow_car else "141518"), 0.25)
	stripe = WorldKit.flat(Color("0b0b0d" if yellow_car else "141518"), 0.6)
	accent = WorldKit.flat(Color(String(cabin["accent"])), 0.25)
	leather = WorldKit.flat(Color("35363d"), 0.45)
	suede = WorldKit.flat(Color("1f2025"), 0.9)
	soft = WorldKit.flat(Color("2a2b31"), 0.7)
	piano = WorldKit.flat(Color("08090b"), 0.12)
	chrome = WorldKit.flat(Color("b9bec6"), 0.2)
	screen_blue = WorldKit.flat(Color("0f2a47"), 0.1)


func eye() -> Vector3:
	return EYE


func look() -> Vector3:
	return LOOK


func build() -> void:
	_build_hood()
	_build_glasshouse()
	_build_dashboard()
	_build_instruments()
	_build_centre_stack()
	_build_wheel()
	_build_console()
	_build_doors()


func _build_hood() -> void:
	_loft([Vector2(-0.6, 0.9), Vector2(-0.95, 0.9), Vector2(-1.4, 0.86), Vector2(-1.85, 0.77)], 0.86, paint)
	for side in [-1.0, 1.0]:
		_sheet([
			[Vector3(side * 0.07, 0.928, -0.6), Vector3(side * 0.26, 0.927, -0.6)],
			[Vector3(side * 0.07, 0.928, -0.95), Vector3(side * 0.26, 0.927, -0.95)],
			[Vector3(side * 0.06, 0.886, -1.4), Vector3(side * 0.23, 0.885, -1.4)],
			[Vector3(side * 0.05, 0.796, -1.85), Vector3(side * 0.2, 0.795, -1.85)],
		], stripe)
	_sheet([
		[Vector3(-0.13, 0.952, -0.72), Vector3(0.13, 0.952, -0.72)],
		[Vector3(-0.17, 0.93, -1.25), Vector3(0.17, 0.93, -1.25)],
	], piano)
	_box(Vector3(1.7, 0.05, 0.1), Vector3(0.0, 0.9, -0.57), suede)


func _build_glasshouse() -> void:
	for side in [-1.0, 1.0]:
		_bar(Vector3(side * 0.82, 0.93, -0.55), Vector3(side * 0.66, 1.43, 0.18), 0.045, suede)
		_bar(Vector3(side * 0.66, 1.43, 0.18), Vector3(side * 0.66, 1.42, 1.25), 0.05, suede)
		_bar(Vector3(side * 0.66, 1.42, 1.25), Vector3(side * 0.82, 1.0, 2.05), 0.1, suede)
		_bar(Vector3(side * 0.9, 0.95, -0.3), Vector3(side * 0.98, 0.99, -0.36), 0.018, piano)
		_box(Vector3(0.19, 0.11, 0.09), Vector3(side * 1.03, 1.0, -0.37), paint, Vector3(0.0, -side * 12.0, 0.0))
		_box(Vector3(0.16, 0.085, 0.006), Vector3(side * 1.02, 1.0, -0.322), WorldKit.flat(Color("8fb4cc"), 0.05), Vector3(0.0, -side * 12.0, 0.0))
		_box(Vector3(0.36, 0.022, 0.15), Vector3(side * 0.38, 1.43, 0.3), soft, Vector3(12.0, 0.0, 0.0))
	_bar(Vector3(-0.66, 1.45, 0.18), Vector3(0.66, 1.45, 0.18), 0.045, suede)
	_box(Vector3(1.36, 0.04, 1.15), Vector3(0.0, 1.49, 0.75), soft)
	_box(Vector3(0.21, 0.062, 0.03), Vector3(0.06, 1.36, 0.12), piano)
	_box(Vector3(0.188, 0.046, 0.006), Vector3(0.06, 1.36, 0.137), WorldKit.flat(Color("7f9bb0"), 0.05))
	_bar(Vector3(0.06, 1.39, 0.11), Vector3(0.06, 1.45, 0.1), 0.008, piano)
	_bar(Vector3(-0.55, 0.942, -0.5), Vector3(0.02, 0.952, -0.46), 0.007, piano)
	_bar(Vector3(0.06, 0.942, -0.5), Vector3(0.55, 0.952, -0.46), 0.007, piano)
	_box(Vector3(1.6, 0.06, 2.7), Vector3(0.0, 0.1, 0.85), suede)
	_box(Vector3(1.68, 0.85, 0.06), Vector3(0.0, 0.52, -0.52), suede)
	_box(Vector3(1.5, 0.06, 0.4), Vector3(0.0, 0.98, 2.15), suede)
	_box(Vector3(1.7, 0.88, 0.06), Vector3(0.0, 0.53, 2.3), suede)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.32, 0.55)
	lamp.light_energy = 0.9
	lamp.omni_range = 2.4
	root.add_child(lamp)


func _build_dashboard() -> void:
	_loft([Vector2(-0.56, 0.925), Vector2(-0.4, 0.95), Vector2(-0.18, 0.945), Vector2(-0.06, 0.915), Vector2(-0.04, 0.875)], HALF_WIDTH, suede)
	_loft([Vector2(-0.04, 0.875), Vector2(-0.075, 0.845), Vector2(-0.07, 0.8)], HALF_WIDTH, leather)
	_loft([Vector2(-0.07, 0.8), Vector2(-0.1, 0.68), Vector2(-0.2, 0.56), Vector2(-0.24, 0.4)], HALF_WIDTH, soft)
	_box(Vector3(0.58, 0.012, 0.014), Vector3(0.52, 0.8, -0.064), accent)
	_box(Vector3(0.18, 0.012, 0.014), Vector3(-0.7, 0.8, -0.064), accent)
	var thread := WorldKit.flat(Color("c79a1c") if String(accent.albedo_color.to_html(false)) == "e8b21c" else Color("a8adb5"), 0.8)
	for step in range(30):
		_box(Vector3(0.012, 0.003, 0.003), Vector3(0.22 + step * 0.02, 0.858, -0.052), thread)
	for side in [-1.0, 1.0]:
		var at := Vector3(side * 0.72, 0.845, -0.05)
		_disc(0.056, 0.03, at, piano)
		_ring(0.062, 0.011, at + Vector3(0.0, 0.0, 0.017), chrome)
		for slat in [-1.0, 0.0, 1.0]:
			_box(Vector3(0.082, 0.006, 0.005), at + Vector3(0.0, slat * 0.022, 0.019), soft)
		_box(Vector3(0.014, 0.014, 0.012), at + Vector3(0.0, 0.0, 0.025), chrome)


func _build_instruments() -> void:
	var centre := Vector3(DRIVER_X, 0.93, -0.06)
	_box(Vector3(0.46, 0.15, 0.06), centre + Vector3(0.0, -0.005, -0.04), piano)
	var hood: Array = []
	for depth in [-0.12, 0.04]:
		var row: Array = []
		for step in range(17):
			var ratio := step / 16.0
			var x := lerpf(-0.255, 0.255, ratio)
			row.append(centre + Vector3(x, 0.052 + sin(ratio * PI) * 0.046, depth))
		hood.append(row)
	_sheet(hood, leather)
	var dial := Color("f4f6fa")
	var rpm := _gauge(centre + Vector3(-0.145, 0.0, 0.0), dial, 0.066)
	rpm.rotation_degrees.z = 100.0
	host._speed_needle = _gauge(centre + Vector3(0.145, 0.0, 0.0), dial, 0.066)
	host._fuel_needle = _gauge(centre + Vector3(-0.04, -0.04, 0.012), dial, 0.027)
	host._health_needle = _gauge(centre + Vector3(0.04, -0.04, 0.012), dial, 0.027)
	_box(Vector3(0.125, 0.07, 0.006), centre + Vector3(0.0, 0.026, 0.004), screen_blue)
	speed_label = _label("0", centre + Vector3(0.0, 0.032, 0.009), 0.034, Color.WHITE)
	_label("km/h", centre + Vector3(0.0, 0.002, 0.009), 0.013, Color("9fb8d6"))


func _build_centre_stack() -> void:
	var tilt := Vector3(9.0, 0.0, 0.0)
	var screen := Vector3(0.04, 0.865, -0.015)
	_box(Vector3(0.275, 0.15, 0.028), screen, piano, tilt)
	_box(Vector3(0.235, 0.12, 0.004), screen + Vector3(0.0, 0.002, 0.016), screen_blue, tilt)
	var road := WorldKit.flat(Color("f2c230"), 0.3)
	var trace: Array = [Vector2(-0.09, -0.035), Vector2(-0.045, -0.01), Vector2(-0.01, -0.018), Vector2(0.035, 0.02), Vector2(0.09, 0.03)]
	for index in range(trace.size() - 1):
		_bar(screen + Vector3(trace[index].x, trace[index].y, 0.022), screen + Vector3(trace[index + 1].x, trace[index + 1].y, 0.022), 0.003, road)
	_label("RN", screen + Vector3(-0.085, 0.038, 0.024), 0.022, Color.WHITE)
	_box(Vector3(0.4, 0.17, 0.03), Vector3(0.04, 0.72, -0.08), leather, tilt)
	for x in [-0.052, 0.132]:
		var at := Vector3(x, 0.722, -0.045)
		_disc(0.06, 0.03, at, piano)
		_ring(0.074, 0.016, at + Vector3(0.0, 0.0, 0.018), chrome)
		_ring(0.061, 0.005, at + Vector3(0.0, 0.0, 0.027), accent)
		for slat in [-1.0, 0.0, 1.0]:
			_box(Vector3(0.088, 0.006, 0.006), at + Vector3(0.0, slat * 0.024, 0.02), soft)
		_box(Vector3(0.018, 0.018, 0.014), at + Vector3(0.0, 0.0, 0.03), chrome)
	for index in range(7):
		var key := Vector3(-0.08 + index * 0.04, 0.625, -0.06)
		_box(Vector3(0.032, 0.022, 0.024), key, piano)
		_box(Vector3(0.022, 0.004, 0.004), key + Vector3(0.0, 0.006, 0.014), chrome)
	_disc(0.022, 0.025, Vector3(DRIVER_X + 0.24, 0.79, -0.05), chrome)
	_disc(0.014, 0.03, Vector3(DRIVER_X + 0.24, 0.79, -0.045), accent)


func _build_wheel() -> void:
	var centre := Vector3(DRIVER_X, 0.805, 0.2)
	var wheel := Node3D.new()
	wheel.position = centre
	wheel.rotation_degrees = Vector3(70.0, 0.0, 0.0)
	root.add_child(wheel)
	var previous := Vector3.ZERO
	for step in range(49):
		var angle := TAU * step / 48.0
		var point := Vector3(sin(angle) * WHEEL_RADIUS, 0.0, minf(cos(angle) * WHEEL_RADIUS, WHEEL_RADIUS * 0.7))
		if step > 0:
			host._rod(wheel, previous, point, 0.018, suede)
		previous = point
	for side in [-1.0, 1.0]:
		host._rod(wheel, Vector3(side * 0.05, 0.0, 0.0), Vector3(side * 0.16, 0.0, 0.025), 0.019, soft)
		WorldKit.box(wheel, Vector3(0.046, 0.012, 0.032), Vector3(side * 0.085, 0.022, 0.008), piano)
		WorldKit.box(wheel, Vector3(0.028, 0.004, 0.006), Vector3(side * 0.085, 0.029, 0.008), chrome)
		WorldKit.box(wheel, Vector3(0.03, 0.01, 0.075), Vector3(side * 0.112, -0.03, -0.045), chrome)
	host._rod(wheel, Vector3(0.0, 0.0, 0.03), Vector3(0.0, 0.0, 0.115), 0.022, soft)
	WorldKit.box(wheel, Vector3(0.03, 0.008, 0.055), Vector3(0.0, 0.022, 0.08), chrome)
	WorldKit.cylinder(wheel, 0.065, 0.058, 0.045, Vector3(0.0, 0.0, 0.004), leather)
	WorldKit.cylinder(wheel, 0.022, 0.022, 0.05, Vector3(0.0, 0.0, 0.004), chrome)
	WorldKit.box(wheel, Vector3(0.014, 0.006, 0.036), Vector3(0.0, 0.01, -WHEEL_RADIUS - 0.012), accent)
	host._steering = wheel
	host._rod(root, centre + Vector3(0.0, -0.02, -0.04), Vector3(DRIVER_X, 0.72, -0.1), 0.045, piano)
	for side in [-1.0, 1.0]:
		_bar(centre + Vector3(side * 0.05, -0.02, -0.07), centre + Vector3(side * 0.19, 0.0, -0.08), 0.009, piano)
	host._build_hands(centre + root.position, WHEEL_RADIUS)
	host._hands.scale = Vector3.ONE * OCCUPANT_SCALE


func _build_console() -> void:
	_box(Vector3(0.28, 0.4, 1.35), Vector3(0.03, 0.34, 0.55), soft)
	_box(Vector3(0.25, 0.012, 0.62), Vector3(0.03, 0.546, 0.3), piano)
	for side in [-1.0, 1.0]:
		_bar(Vector3(0.03 + side * 0.14, 0.55, -0.06), Vector3(0.03 + side * 0.14, 0.55, 1.2), 0.012, accent if side > 0.0 else chrome)
	var boot := Vector3(-0.015, 0.575, 0.22)
	WorldKit.cylinder(root, 0.058, 0.026, 0.07, boot, leather)
	_bar(boot, boot + Vector3(0.0, 0.085, 0.02), 0.012, chrome)
	_box(Vector3(0.046, 0.075, 0.056), boot + Vector3(0.0, 0.125, 0.03), leather, Vector3(14.0, 0.0, 0.0))
	_box(Vector3(0.048, 0.014, 0.058), boot + Vector3(0.0, 0.17, 0.042), chrome, Vector3(14.0, 0.0, 0.0))
	for z in [0.22, 0.34]:
		_disc(0.04, 0.012, Vector3(0.1, 0.556, z + 0.16), chrome, 0.0)
		_disc(0.033, 0.014, Vector3(0.1, 0.557, z + 0.16), suede, 0.0)
	_box(Vector3(0.045, 0.014, 0.06), Vector3(-0.06, 0.558, 0.38), chrome)
	_box(Vector3(0.05, 0.016, 0.04), Vector3(-0.06, 0.558, 0.48), piano)
	_box(Vector3(0.24, 0.09, 0.42), Vector3(0.03, 0.59, 0.95), leather)


func _build_doors() -> void:
	for side in [-1.0, 1.0]:
		var x: float = side * HALF_WIDTH
		_box(Vector3(0.07, 0.82, 2.0), Vector3(x + side * 0.03, 0.52, 0.55), soft)
		_bar(Vector3(x, 0.94, -0.45), Vector3(x, 0.96, 1.6), 0.028, leather)
		_box(Vector3(0.02, 0.014, 1.15), Vector3(x - side * 0.012, 0.845, 0.35), accent)
		_box(Vector3(0.09, 0.07, 0.6), Vector3(x - side * 0.03, 0.68, 0.55), leather)
		_box(Vector3(0.014, 0.025, 0.12), Vector3(x - side * 0.02, 0.79, 0.2), chrome)
		_disc(0.11, 0.02, Vector3(x - side * 0.015, 0.42, -0.02), piano, 0.0).rotation_degrees = Vector3(0.0, 0.0, 90.0)


func build_seats(count: int) -> Array:
	var seats: Array = []
	for index in range(mini(count, SEATS.size())):
		var spot: Vector3 = SEATS[index]
		var wide := 0.42 if index > 0 else 0.5
		_seat(spot, wide)
		var body := People.spawn(root, index * 5 + 1, "sit")
		body.position = spot + Vector3(0.0, 0.02, -0.04)
		body.rotation_degrees.y = 180.0
		body.scale = Vector3.ONE * OCCUPANT_SCALE
		body.visible = false
		seats.append({"body": body})
	_seat(Vector3(DRIVER_X, 0.5, 0.98), 0.5)
	return seats


func _seat(spot: Vector3, wide: float) -> void:
	_box(Vector3(wide, 0.12, 0.46), spot + Vector3(0.0, -0.14, 0.0), leather)
	_box(Vector3(wide * 0.62, 0.55, 0.1), spot + Vector3(0.0, 0.19, 0.24), suede, Vector3(12.0, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		var edge: float = side * wide * 0.42
		_bar(spot + Vector3(edge, -0.08, -0.2), spot + Vector3(edge, -0.08, 0.2), 0.045, leather)
		_bar(spot + Vector3(edge, -0.05, 0.21), spot + Vector3(edge * 0.9, 0.48, 0.32), 0.055, leather)
		_box(Vector3(0.008, 0.46, 0.01), spot + Vector3(side * wide * 0.2, 0.2, 0.18), accent, Vector3(12.0, 0.0, 0.0))
	_box(Vector3(0.22, 0.15, 0.09), spot + Vector3(0.0, 0.57, 0.35), leather)
