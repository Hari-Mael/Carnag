class_name CamaroCockpit
extends Cockpit

const DRIVER_X := -0.38
const HALF_WIDTH := 0.84
const EYE := Vector3(DRIVER_X, 1.24, 0.74)
const LOOK := Vector3(0.05, -0.5, -1.6)
const OCCUPANT_SCALE := 0.86
const WHEEL_RADIUS := 0.175
const SEATS := [Vector3(0.4, 0.5, 0.98), Vector3(-0.44, 0.52, 1.82), Vector3(0.44, 0.52, 1.82), Vector3(0.0, 0.52, 1.82)]
const NEON_THEME := {"ambient": "1f7bff", "insert": "e06a1f", "panel": "15161b", "stitch": "2f86ff", "seat": "17181d"}
const YELLOW_THEME := {"ambient": "ffd21f", "insert": "f2bd00", "panel": "f2bd00", "stitch": "f2bd00", "seat": "141416"}
const YELLOW_VEHICLES := ["chevrolet-camaro-jaune", "chevrolet-camaro-orange"]

var paint: StandardMaterial3D
var stripe: StandardMaterial3D
var ambient: StandardMaterial3D
var insert: StandardMaterial3D
var panel: StandardMaterial3D
var stitch: StandardMaterial3D
var leather: StandardMaterial3D
var suede: StandardMaterial3D
var soft: StandardMaterial3D
var piano: StandardMaterial3D
var chrome: StandardMaterial3D
var display: StandardMaterial3D
var theme_colors: Dictionary


func _init(owner: BusInterior, front: float, vehicle_id: String) -> void:
	super(owner, front)
	theme_colors = YELLOW_THEME if vehicle_id in YELLOW_VEHICLES else NEON_THEME
	var body: Color = VehicleBuilder.SPECS[vehicle_id]["base"]
	paint = WorldKit.flat(body, 0.25)
	stripe = WorldKit.flat(Color("0b0b0d") if vehicle_id == "chevrolet-camaro-jaune" else body, 0.6)
	ambient = _glow(Color(String(theme_colors["ambient"])))
	insert = WorldKit.flat(Color(String(theme_colors["insert"])), 0.55)
	panel = WorldKit.flat(Color(String(theme_colors["panel"])), 0.45)
	stitch = WorldKit.flat(Color(String(theme_colors["stitch"])), 0.8)
	leather = WorldKit.flat(Color(String(theme_colors["seat"])).lightened(0.08), 0.45)
	suede = WorldKit.flat(Color("1c1d22"), 0.9)
	soft = WorldKit.flat(Color("292a30"), 0.7)
	piano = WorldKit.flat(Color("08090b"), 0.12)
	chrome = WorldKit.flat(Color("b9bec6"), 0.2)
	display = _glow(Color("0a1b33"))


func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _strip(points: Array, radius: float, material: Material) -> void:
	for index in range(points.size() - 1):
		_bar(points[index], points[index + 1], radius, material)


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
	_loft([Vector2(-0.56, 0.915), Vector2(-0.4, 0.93), Vector2(-0.18, 0.92), Vector2(-0.07, 0.89), Vector2(-0.06, 0.86)], HALF_WIDTH, suede)
	_loft([Vector2(-0.06, 0.86), Vector2(-0.1, 0.835), Vector2(-0.09, 0.8)], HALF_WIDTH, leather)
	_loft([Vector2(-0.09, 0.8), Vector2(-0.12, 0.68), Vector2(-0.2, 0.56), Vector2(-0.24, 0.4)], HALF_WIDTH, soft)
	_box(Vector3(0.5, 0.095, 0.02), Vector3(0.55, 0.755, -0.085), panel, Vector3(8.0, 0.0, 0.0))
	_box(Vector3(0.16, 0.095, 0.02), Vector3(-0.71, 0.755, -0.085), panel, Vector3(8.0, 0.0, 0.0))
	_strip([Vector3(-0.82, 0.83, -0.05), Vector3(-0.3, 0.822, -0.064), Vector3(0.28, 0.822, -0.064), Vector3(0.82, 0.83, -0.05)], 0.006, ambient)
	_strip([Vector3(0.28, 0.7, -0.075), Vector3(0.8, 0.705, -0.062)], 0.004, ambient)
	for step in range(28):
		_box(Vector3(0.012, 0.003, 0.003), Vector3(0.26 + step * 0.02, 0.858, -0.062), stitch)
	for side in [-1.0, 1.0]:
		var at := Vector3(side * 0.72, 0.855, -0.055)
		_disc(0.05, 0.03, at, piano)
		_ring(0.058, 0.009, at + Vector3(0.0, 0.0, 0.017), chrome)
		_ring(0.046, 0.004, at + Vector3(0.0, 0.0, 0.02), ambient)
		for slat in [-1.0, 0.0, 1.0]:
			_box(Vector3(0.076, 0.005, 0.005), at + Vector3(0.0, slat * 0.02, 0.019), soft)


func _build_instruments() -> void:
	var cluster := Vector3(DRIVER_X, 0.925, -0.065)
	var centre := Vector3(0.07, 0.915, -0.045)
	_box(Vector3(0.48, 0.15, 0.022), cluster + Vector3(0.0, 0.0, -0.016), piano)
	_box(Vector3(0.455, 0.128, 0.004), cluster + Vector3(0.0, 0.0, -0.003), display)
	_box(Vector3(0.4, 0.152, 0.022), centre + Vector3(0.0, 0.0, -0.016), piano, Vector3(0.0, -12.0, 0.0))
	_box(Vector3(0.375, 0.128, 0.004), centre + Vector3(0.0, 0.0, -0.002), display, Vector3(0.0, -12.0, 0.0))
	_box(Vector3(0.09, 0.15, 0.022), Vector3(-0.135, 0.92, -0.08), piano)
	_strip([cluster + Vector3(-0.235, -0.076, 0.0), cluster + Vector3(0.235, -0.076, 0.0), centre + Vector3(-0.19, -0.078, -0.035), centre + Vector3(0.19, -0.078, 0.045)], 0.003, ambient)
	var dial := Color(String(theme_colors["ambient"]))
	var rpm := _gauge(cluster + Vector3(-0.15, 0.0, 0.004), dial, 0.056)
	rpm.rotation_degrees.z = 100.0
	host._speed_needle = _gauge(cluster + Vector3(0.15, 0.0, 0.004), dial, 0.056)
	host._fuel_needle = _gauge(cluster + Vector3(-0.045, -0.034, 0.006), dial, 0.023)
	host._health_needle = _gauge(cluster + Vector3(0.045, -0.034, 0.006), dial, 0.023)
	speed_label = _label("0", cluster + Vector3(0.0, 0.028, 0.008), 0.044, Color.WHITE)
	_label("km/h", cluster + Vector3(0.0, -0.001, 0.008), 0.013, Color("9fb8d6"))
	_build_map(centre)


func _build_map(centre: Vector3) -> void:
	var screen := Node3D.new()
	screen.position = centre
	screen.rotation_degrees = Vector3(0.0, -12.0, 0.0)
	root.add_child(screen)
	var street := _glow(Color("23456f"))
	for line in range(4):
		WorldKit.box(screen, Vector3(0.23, 0.002, 0.001), Vector3(-0.06, -0.045 + line * 0.03, 0.002), street)
		WorldKit.box(screen, Vector3(0.002, 0.11, 0.001), Vector3(-0.15 + line * 0.06, 0.0, 0.002), street)
	var trace: Array = [Vector2(-0.15, -0.045), Vector2(-0.09, -0.015), Vector2(-0.04, -0.022), Vector2(0.0, 0.02), Vector2(0.05, 0.042)]
	for index in range(trace.size() - 1):
		host._rod(screen, Vector3(trace[index].x, trace[index].y, 0.004), Vector3(trace[index + 1].x, trace[index + 1].y, 0.004), 0.0035, ambient)
	for row in range(3):
		WorldKit.box(screen, Vector3(0.085, 0.03, 0.002), Vector3(0.125, -0.038 + row * 0.038, 0.002), _glow(Color("16335c")))
		WorldKit.box(screen, Vector3(0.018, 0.018, 0.002), Vector3(0.095, -0.038 + row * 0.038, 0.004), insert)


func _build_centre_stack() -> void:
	var tilt := Vector3(14.0, 0.0, 0.0)
	_box(Vector3(0.44, 0.07, 0.03), Vector3(0.07, 0.785, -0.085), piano, tilt)
	for x in [-0.03, 0.17]:
		for slat in [-1.0, 0.0, 1.0]:
			_box(Vector3(0.17, 0.005, 0.006), Vector3(x, 0.785 + slat * 0.017, -0.065), soft, tilt)
		_box(Vector3(0.014, 0.05, 0.014), Vector3(x, 0.785, -0.058), chrome, tilt)
	_strip([Vector3(-0.15, 0.743, -0.068), Vector3(0.29, 0.743, -0.068)], 0.004, ambient)
	_box(Vector3(0.36, 0.13, 0.03), Vector3(0.05, 0.665, -0.085), piano, Vector3(24.0, 0.0, 0.0))
	_box(Vector3(0.2, 0.08, 0.004), Vector3(0.05, 0.668, -0.067), display, Vector3(24.0, 0.0, 0.0))
	_label("22°   22°", Vector3(0.05, 0.672, -0.06), 0.022, Color.WHITE)
	for x in [-0.09, 0.19]:
		_disc(0.02, 0.028, Vector3(x, 0.655, -0.055), chrome, 114.0)
	_disc(0.018, 0.025, Vector3(DRIVER_X + 0.24, 0.775, -0.06), chrome)
	_disc(0.012, 0.03, Vector3(DRIVER_X + 0.24, 0.775, -0.055), insert)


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
			if step % 2 == 0:
				WorldKit.box(wheel, Vector3(0.004, 0.004, 0.004), point + Vector3(0.0, 0.019, 0.0), stitch)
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
	WorldKit.box(wheel, Vector3(0.016, 0.01, 0.038), Vector3(0.0, 0.012, -WHEEL_RADIUS), insert)
	host._steering = wheel
	host._rod(root, centre + Vector3(0.0, -0.02, -0.04), Vector3(DRIVER_X, 0.72, -0.1), 0.045, piano)
	for side in [-1.0, 1.0]:
		_bar(centre + Vector3(side * 0.05, -0.02, -0.07), centre + Vector3(side * 0.19, 0.0, -0.08), 0.009, piano)
	host._build_hands(centre + root.position, WHEEL_RADIUS)
	host._hands.scale = Vector3.ONE * OCCUPANT_SCALE


func _build_console() -> void:
	_box(Vector3(0.3, 0.4, 1.35), Vector3(0.03, 0.34, 0.55), soft)
	_box(Vector3(0.27, 0.014, 0.9), Vector3(0.03, 0.548, 0.38), piano)
	for side in [-1.0, 1.0]:
		var edge: float = 0.03 + side * 0.152
		_bar(Vector3(edge, 0.555, -0.08), Vector3(edge, 0.555, 1.15), 0.016, panel)
		_bar(Vector3(edge, 0.575, -0.08), Vector3(edge, 0.575, 1.15), 0.004, ambient)
	_box(Vector3(0.17, 0.004, 0.16), Vector3(0.03, 0.558, 0.07), display)
	for row in range(2):
		for column in range(4):
			_box(Vector3(0.028, 0.004, 0.022), Vector3(-0.03 + column * 0.04, 0.562, 0.04 + row * 0.05), _glow(Color("2a4e7d")))
	var boot := Vector3(-0.01, 0.575, 0.27)
	_disc(0.052, 0.02, boot + Vector3(0.0, -0.012, 0.0), chrome, 0.0)
	WorldKit.cylinder(root, 0.046, 0.024, 0.055, boot + Vector3(0.0, 0.015, 0.0), leather)
	_box(Vector3(0.044, 0.07, 0.062), boot + Vector3(0.0, 0.08, 0.012), leather, Vector3(16.0, 0.0, 0.0))
	_box(Vector3(0.046, 0.012, 0.064), boot + Vector3(0.0, 0.118, 0.022), chrome, Vector3(16.0, 0.0, 0.0))
	_box(Vector3(0.03, 0.006, 0.03), boot + Vector3(0.0, 0.127, 0.026), insert, Vector3(16.0, 0.0, 0.0))
	_disc(0.032, 0.024, Vector3(0.11, 0.562, 0.26), chrome, 0.0)
	_disc(0.024, 0.028, Vector3(0.11, 0.563, 0.26), piano, 0.0)
	for z in [0.44, 0.55]:
		_disc(0.042, 0.012, Vector3(0.06, 0.558, z), chrome, 0.0)
		_disc(0.035, 0.014, Vector3(0.06, 0.559, z), suede, 0.0)
	_box(Vector3(0.25, 0.09, 0.42), Vector3(0.03, 0.59, 0.95), leather)
	for x in [-0.07, 0.13]:
		_box(Vector3(0.004, 0.004, 0.4), Vector3(x, 0.636, 0.95), stitch)


func _build_doors() -> void:
	for side in [-1.0, 1.0]:
		var x: float = side * HALF_WIDTH
		_box(Vector3(0.07, 0.82, 2.0), Vector3(x + side * 0.03, 0.52, 0.55), soft)
		_bar(Vector3(x, 0.94, -0.45), Vector3(x, 0.96, 1.6), 0.028, leather)
		_box(Vector3(0.018, 0.13, 0.95), Vector3(x - side * 0.006, 0.805, 0.32), insert, Vector3(-3.0, 0.0, 0.0))
		_strip([Vector3(x - side * 0.02, 0.89, -0.4), Vector3(x - side * 0.022, 0.87, 0.9), Vector3(x - side * 0.022, 0.72, 1.3)], 0.006, ambient)
		_box(Vector3(0.09, 0.07, 0.6), Vector3(x - side * 0.03, 0.68, 0.55), leather)
		_box(Vector3(0.014, 0.025, 0.12), Vector3(x - side * 0.026, 0.79, 0.16), chrome)
		_disc(0.11, 0.02, Vector3(x - side * 0.015, 0.42, -0.02), piano, 0.0).rotation_degrees = Vector3(0.0, 0.0, 90.0)
		_ring(0.08, 0.006, Vector3(x - side * 0.03, 0.42, -0.02), ambient)
		root.get_child(root.get_child_count() - 1).rotation_degrees = Vector3(0.0, 0.0, 90.0)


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
	_box(Vector3(wide * 0.5, 0.012, 0.4), spot + Vector3(0.0, -0.074, 0.0), suede)
	_box(Vector3(wide * 0.62, 0.55, 0.1), spot + Vector3(0.0, 0.19, 0.24), suede, Vector3(12.0, 0.0, 0.0))
	for side in [-1.0, 1.0]:
		var edge: float = side * wide * 0.42
		_bar(spot + Vector3(edge, -0.08, -0.2), spot + Vector3(edge, -0.08, 0.2), 0.045, leather)
		_bar(spot + Vector3(edge, -0.05, 0.21), spot + Vector3(edge * 0.9, 0.48, 0.32), 0.055, leather)
		_box(Vector3(0.012, 0.46, 0.012), spot + Vector3(side * wide * 0.2, 0.2, 0.178), insert, Vector3(12.0, 0.0, 0.0))
		_box(Vector3(0.01, 0.01, 0.38), spot + Vector3(side * wide * 0.26, -0.072, 0.0), stitch)
	_box(Vector3(0.22, 0.15, 0.09), spot + Vector3(0.0, 0.57, 0.35), leather)
	_box(Vector3(0.1, 0.018, 0.008), spot + Vector3(0.0, 0.57, 0.302), insert)
