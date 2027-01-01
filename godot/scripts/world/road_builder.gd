class_name RoadBuilder
extends Node3D

const ROAD_WIDTH := 10.0
const SIDEWALK_WIDTH := 2.4
const SIDEWALK_HEIGHT := 0.2
const DASH_LENGTH := 3.0
const DASH_PERIOD := 6.0
const CURB_PERIOD := 4.0
const CHUNK := 120.0
const URBAN_REACH := 62.0
const CURB_RED := Color(0.85, 0.12, 0.12)
const CURB_WHITE := Color(0.96, 0.96, 0.94)
const LINE_WHITE := Color(0.95, 0.95, 0.9)
const SHOULDER_COLOR := Color("704630")
const DIRT_COLOR := Color("80492e")

var _path: RoadPath


func build(path: RoadPath, urban_stops: Array, cities: Array, km_to_world: float) -> void:
	_path = path
	var urban := _urban_ranges(urban_stops)
	var start := -150.0
	var end := path.length + 30.0
	var asphalt := SurfaceTextures.asphalt()
	var dirt := WorldKit.textured("soil", DIRT_COLOR, 4.0)
	var shoulder := WorldKit.textured("soil", SHOULDER_COLOR, 3.0)
	var line := WorldKit.flat(LINE_WHITE)
	var s := start
	while s < end:
		var next := minf(s + CHUNK, end)
		var paved := String(path.section_at((s + next) * 0.5)[3]) == "tar"
		add_child(path.ribbon(s, next, -ROAD_WIDTH * 0.5, ROAD_WIDTH * 0.5, 0.06, asphalt if paved else dirt))
		for side in [-1.0, 1.0]:
			if paved:
				add_child(path.ribbon(s, next, side * 4.55 - 0.075, side * 4.55 + 0.075, 0.075, line))
			var inner: float = side * ROAD_WIDTH * 0.5
			var outer: float = side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH)
			add_child(path.ribbon(s, next, minf(inner, outer), maxf(inner, outer), 0.045, shoulder))
		s = next
	for span in urban:
		var walk := WorldKit.textured("paving", Color("8f8b84"), 2.4)
		for side in [-1.0, 1.0]:
			var inner: float = side * ROAD_WIDTH * 0.5
			var outer: float = side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH)
			add_child(path.ribbon(span.x, span.y, minf(inner, outer), maxf(inner, outer), SIDEWALK_HEIGHT, walk))
	_build_dashes(start, end)
	_build_curbs(urban)
	_build_damage(cities, km_to_world)


func _urban_ranges(stops: Array) -> Array:
	var spans: Array = []
	for stop in stops:
		var span := Vector2(float(stop) - URBAN_REACH, float(stop) + URBAN_REACH)
		if not spans.is_empty() and span.x <= (spans.back() as Vector2).y:
			spans[spans.size() - 1] = Vector2((spans.back() as Vector2).x, span.y)
		else:
			spans.append(span)
	return spans


func _build_dashes(start: float, end: float) -> void:
	var transforms: Array = []
	var s := start
	while s < end:
		if String(_path.section_at(s)[3]) == "tar":
			transforms.append(_path.pose(s + DASH_LENGTH * 0.5, 0.0, 0.075))
		s += DASH_PERIOD
	_add_multimesh(transforms, Vector3(0.18, 0.02, DASH_LENGTH), WorldKit.flat(LINE_WHITE))


func _build_curbs(spans: Array) -> void:
	var red: Array = []
	var white: Array = []
	for span in spans:
		for side in [-1.0, 1.0]:
			var index := 0
			var s: float = span.x
			while s < span.y:
				var transform := _path.pose(s + CURB_PERIOD * 0.5, side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH), SIDEWALK_HEIGHT * 0.5 + 0.01)
				(red if index % 2 == 0 else white).append(transform)
				index += 1
				s += CURB_PERIOD
	var size := Vector3(0.25, SIDEWALK_HEIGHT + 0.02, CURB_PERIOD)
	_add_multimesh(red, size, WorldKit.flat(CURB_RED))
	_add_multimesh(white, size, WorldKit.flat(CURB_WHITE))


func _build_damage(cities: Array, km_to_world: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(cities[cities.size() - 1]["name"]))
	var holes: Array = []
	var mud: Array = []
	for index in range(cities.size() - 1):
		var condition := String(cities[index]["condition"])
		if condition == "tarmac":
			continue
		var from := float(cities[index]["km"]) * km_to_world + URBAN_REACH
		var to := float(cities[index + 1]["km"]) * km_to_world - URBAN_REACH
		var s := from
		while s < to:
			var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(rng.randf_range(0.4, 1.1), 1.0, rng.randf_range(0.5, 1.6)))
			var transform := Transform3D(basis, _path.point(s, rng.randf_range(-4.0, 4.0), 0.068))
			(mud if condition == "muddy" else holes).append(transform)
			s += rng.randf_range(2.5, 9.0) if condition != "bumpy" else rng.randf_range(10.0, 24.0)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.7
	disc.bottom_radius = 0.7
	disc.height = 0.006
	disc.radial_segments = 9
	_add_instances(holes, disc, WorldKit.flat(Color("1d1c1e"), 1.0))
	_add_instances(mud, disc, WorldKit.textured("soil", Color("6e3f26"), 2.0))


func _add_multimesh(transforms: Array, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_add_instances(transforms, mesh, material)


func _add_instances(transforms: Array, mesh: Mesh, material: Material) -> void:
	if transforms.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	add_child(instance)
