class_name RoadPath
extends RefCounted

const DATA_PATH := "res://data/road_shapes.json"
const STEP := 2.0
const MARGIN := 320.0
const MIN_RADIUS := 45.0
const MAX_HEADING := deg_to_rad(55.0)
const TWIST_DEGREES := {"low": 4.0, "medium": 13.0, "high": 23.0}
const URBAN_CALM := 45.0
const URBAN_FADE := 90.0

var length := 0.0

var _points := PackedVector2Array()
var _headings := PackedFloat32Array()
var _sections: Array = []
var _km_to_world := 2.0
var _calm := PackedFloat32Array()


static func create(circuit_id: String, cities: Array, km_to_world: float) -> RoadPath:
	var path := RoadPath.new()
	if circuit_id.ends_with("-retour"):
		var total := float(cities[cities.size() - 1]["km"])
		var forward_cities: Array = []
		for index in range(cities.size() - 1, -1, -1):
			var city: Dictionary = cities[index].duplicate()
			city["km"] = total - float(cities[index]["km"])
			forward_cities.append(city)
		var forward := RoadPath.new()
		forward._build(circuit_id.trim_suffix("-retour"), forward_cities, km_to_world)
		path._adopt_reversed(forward, total)
	else:
		path._build(circuit_id, cities, km_to_world)
	path._calm = RoadRelief.calm_points(cities, km_to_world)
	return path


func _adopt_reversed(forward: RoadPath, total_km: float) -> void:
	length = forward.length
	_km_to_world = forward._km_to_world
	var count := forward._points.size()
	for index in range(count):
		var source := count - 1 - index
		_points.append(forward._points[source])
		_headings.append(forward._headings[source] + PI)
	var origin := _points[int(MARGIN / STEP)]
	for index in range(count):
		_points[index] = _points[index] - origin
	for index in range(forward._sections.size() - 1, -1, -1):
		var section: Array = forward._sections[index].duplicate()
		section[0] = total_km - float(forward._sections[index][1])
		section[1] = total_km - float(forward._sections[index][0])
		_sections.append(section)


func _build(circuit_id: String, cities: Array, km_to_world: float) -> void:
	_km_to_world = km_to_world
	length = float(cities[cities.size() - 1]["km"]) * km_to_world
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	var shape: Dictionary = data["circuits"].get(circuit_id, {"headings": [], "sections": []})
	_sections = shape["sections"]
	var stops := PackedFloat32Array()
	for city in cities:
		stops.append(float(city["km"]) * km_to_world)
	var max_turn := STEP / MIN_RADIUS
	var point := Vector2(0.0, MARGIN)
	var heading := 0.0
	var samples := int((length + MARGIN * 2.0) / STEP) + 1
	for index in range(samples):
		var s := index * STEP - MARGIN
		var wanted := _wanted_heading(shape["headings"], s, stops)
		heading += clampf(wanted - heading, -max_turn, max_turn)
		_points.append(point)
		_headings.append(heading)
		point += Vector2(sin(heading), -cos(heading)) * STEP


func _wanted_heading(samples: Array, s: float, stops: PackedFloat32Array) -> float:
	if s <= 0.0 or s >= length or samples.is_empty():
		return 0.0
	var km := s / _km_to_world
	var spacing := 4.0
	var index := clampi(int(km / spacing), 0, samples.size() - 1)
	while index > 0 and float(samples[index][0]) > km:
		index -= 1
	while index < samples.size() - 1 and float(samples[index + 1][0]) <= km:
		index += 1
	var current: Array = samples[index]
	var next: Array = samples[mini(index + 1, samples.size() - 1)]
	var span := maxf(float(next[0]) - float(current[0]), 0.001)
	var real := deg_to_rad(lerpf(float(current[1]), float(next[1]), clampf((km - float(current[0])) / span, 0.0, 1.0)))
	var amplitude := deg_to_rad(float(TWIST_DEGREES.get(String(section_at(s)[2]), 0.0)))
	var twist := amplitude * (sin(TAU * s / 96.0) + 0.45 * sin(TAU * s / 57.0 + 1.3))
	var nearest := INF
	for stop in stops:
		nearest = minf(nearest, absf(s - stop))
	var calm := lerpf(0.35, 1.0, smoothstep(URBAN_CALM, URBAN_FADE, nearest))
	return clampf((real + twist) * calm, -MAX_HEADING, MAX_HEADING)


func section_at(s: float) -> Array:
	var km := s / _km_to_world
	for section in _sections:
		if km < float(section[1]):
			return section
	return _sections.back() if not _sections.is_empty() else [0.0, 0.0, "low", "tar"]


func _locate(s: float) -> Vector2:
	var at := clampf((s + MARGIN) / STEP, 0.0, _points.size() - 1.001)
	return Vector2(floorf(at), at - floorf(at))


func heading(s: float) -> float:
	var at := _locate(s)
	return lerp_angle(_headings[int(at.x)], _headings[int(at.x) + 1], at.y)


func curvature(s: float) -> float:
	return (heading(s + 3.0) - heading(s - 3.0)) / 6.0


func elevation(s: float) -> float:
	if s <= 0.0 or s >= length:
		return 0.0
	return RoadRelief.height(s, _calm)


func is_open_road(s: float) -> bool:
	for stop: float in _calm:
		if absf(s - stop) < RoadRelief.CALM_FAR:
			return false
	return true


func point(s: float, lateral: float = 0.0, height: float = 0.0) -> Vector3:
	var at := _locate(s)
	var centre := _points[int(at.x)].lerp(_points[int(at.x) + 1], at.y)
	var angle := heading(s)
	return Vector3(centre.x + cos(angle) * lateral, height + elevation(s), centre.y + sin(angle) * lateral)


func pose(s: float, lateral: float = 0.0, height: float = 0.0, yaw: float = 0.0) -> Transform3D:
	var pitch := atan((elevation(s + 2.0) - elevation(s - 2.0)) / 4.0)
	var basis := Basis(Vector3.UP, -heading(s)) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.UP, yaw)
	return Transform3D(basis, point(s, lateral, height))


func bounds() -> Rect2:
	var rect := Rect2(_points[0], Vector2.ZERO)
	for index in range(0, _points.size(), 8):
		rect = rect.expand(_points[index])
	return rect


func ribbon(s_from: float, s_to: float, left: float, right: float, height: float, material: Material) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(1, ceili((s_to - s_from) / (STEP * 2.0)))
	for index in range(steps):
		var near := lerpf(s_from, s_to, float(index) / steps)
		var far := lerpf(s_from, s_to, float(index + 1) / steps)
		var corners := [point(near, left, height), point(far, left, height), point(near, right, height), point(far, left, height), point(far, right, height), point(near, right, height)]
		for corner in corners:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(corner)
	var instance := MeshInstance3D.new()
	instance.mesh = surface.commit()
	instance.material_override = material
	return instance


func bend(root: Node3D) -> void:
	for child in root.get_children():
		if not child is Node3D:
			continue
		var node := child as Node3D
		var at := node.position
		var mesh := node as MeshInstance3D
		if mesh != null and mesh.mesh is BoxMesh and (mesh.mesh as BoxMesh).size.z > 16.0:
			var size := (mesh.mesh as BoxMesh).size
			root.add_child(ribbon(-at.z - size.z * 0.5, -at.z + size.z * 0.5, at.x - size.x * 0.5, at.x + size.x * 0.5, at.y + size.y * 0.5, mesh.material_override))
			root.remove_child(mesh)
			mesh.free()
			continue
		var turn := Basis(Vector3.UP, -heading(-at.z))
		node.transform = Transform3D(turn * node.transform.basis, point(-at.z, at.x, at.y))
