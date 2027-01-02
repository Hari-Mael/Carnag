class_name RouteMap
extends Control

const DATA_PATH := "res://data/madagascar_adm1.geojson"
const NAME_ALIASES := {"Matsiatra Ambony": "Haute Matsiatra"}
const SPLIT_REGIONS := {"Vatovavy-Fitovinany": ["Vatovavy", "Fitovinany"]}
const NETWORK_PATH := "res://data/rn_network.json"
const RN_COLOR := Color(0.96, 0.93, 0.82, 0.75)
const CASING_COLOR := Color(0.1, 0.12, 0.08)
const SHIELD_COLOR := Color(0.75, 0.12, 0.1)
const LON_MIN := 43.0
const LON_MAX := 51.0
const LAT_MIN := -26.0
const LAT_MAX := -11.5
const POINT_RADIUS := 5.0
const LAND_COLOR := Color(0.36, 0.52, 0.3)
const REGION_EDGE := Color(0.15, 0.2, 0.12)
const CURRENT_FILL := Color(0.85, 0.3, 0.25, 0.6)
const ROUTE_COLOR := Color(1.0, 0.8, 0.2)
const SILHOUETTE: Array = [
	[49.3, -12.0], [50.5, -15.0], [50.4, -16.5], [49.7, -17.5], [49.4, -19.0], [49.5, -21.0],
	[48.0, -23.0], [47.0, -25.0], [45.2, -25.5], [43.7, -24.0], [43.2, -22.0], [44.0, -20.0],
	[44.4, -18.0], [44.0, -16.5], [46.5, -15.5], [47.8, -14.5], [49.0, -12.2],
]

var _regions: Array = []
var _circuit_regions: Array = []
var _current_region := ""
var _polygons: Array = []
var _network: Dictionary = {}
var _circuit_id := ""


func _ready() -> void:
	_polygons = _load_polygons()
	_network = _load_network()


func set_data(regions: Array, circuit_region_names: Array, current_region: String, circuit_id: String = "") -> void:
	_circuit_id = circuit_id.trim_suffix("-retour")
	_regions = regions
	_circuit_regions = circuit_region_names
	_current_region = current_region
	queue_redraw()


func has_official_outlines() -> bool:
	return not _polygons.is_empty()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.2, 0.28))
	if _polygons.is_empty():
		_draw_silhouette()
	else:
		_draw_official_outlines()
	_draw_network()
	_draw_route()
	_draw_regions()
	_draw_shields()
	_draw_attribution()


func _draw_silhouette() -> void:
	var points := PackedVector2Array()
	for coord in SILHOUETTE:
		points.append(_to_screen(float(coord[0]), float(coord[1])))
	draw_colored_polygon(points, LAND_COLOR)
	points.append(points[0])
	draw_polyline(points, REGION_EDGE, 1.5)


func _draw_official_outlines() -> void:
	for polygon_data in _polygons:
		var is_current := String(polygon_data["name"]) == _current_region
		for ring in polygon_data["rings"]:
			var projected := PackedVector2Array()
			for coord in ring:
				projected.append(_to_screen(float(coord[0]), float(coord[1])))
			if projected.size() >= 3:
				draw_colored_polygon(projected, CURRENT_FILL if is_current else LAND_COLOR)
				projected.append(projected[0])
				draw_polyline(projected, REGION_EDGE, 1.0)


func _draw_network() -> void:
	for ref in _network.get("roads", {}):
		for line in _network["roads"][ref]:
			if line.size() >= 2:
				draw_polyline(_project_line(line), RN_COLOR, 1.2, true)


func _draw_shields() -> void:
	var font := ThemeDB.fallback_font
	var placed: Array[Rect2] = []
	for ref in _network.get("roads", {}):
		var longest: Array = []
		for line in _network["roads"][ref]:
			if line.size() > longest.size():
				longest = line
		if longest.size() < 2:
			continue
		var points := _project_line(longest)
		var extent := Rect2(points[0], Vector2.ZERO)
		for point in points:
			extent = extent.expand(point)
		if extent.size.length() < 40.0:
			continue
		var anchor := points[points.size() / 2]
		var text_size := font.get_string_size(String(ref), HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		var shield := Rect2(anchor - text_size * 0.5 - Vector2(3.0, 1.0), text_size + Vector2(6.0, 2.0))
		if placed.any(func(other: Rect2) -> bool: return other.intersects(shield)):
			continue
		placed.append(shield)
		draw_rect(shield, SHIELD_COLOR)
		draw_rect(shield, Color.WHITE, false, 1.0)
		draw_string(font, shield.position + Vector2(3.0, font.get_ascent(11) + 1.0), String(ref), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)


func _draw_attribution() -> void:
	if _network.is_empty():
		return
	draw_string(ThemeDB.fallback_font, Vector2(8.0, size.y - 24.0), String(_network["attribution"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)


func _project_line(line: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for coord in line:
		points.append(_to_screen(float(coord[0]), float(coord[1])))
	return points


func _load_network() -> Dictionary:
	if not FileAccess.file_exists(NETWORK_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(NETWORK_PATH))
	return parsed if parsed is Dictionary else {}


func _draw_route() -> void:
	var path: Array = _network.get("circuits", {}).get(_circuit_id, [])
	if path.size() >= 2:
		var points := _project_line(path)
		draw_polyline(points, CASING_COLOR, 6.0, true)
		draw_polyline(points, ROUTE_COLOR, 3.5, true)
		return
	var previous := Vector2.ZERO
	var has_previous := false
	for region_name in _circuit_regions:
		var region := _find(String(region_name))
		if region.is_empty():
			continue
		var point := _project(region)
		if has_previous:
			draw_line(previous, point, ROUTE_COLOR, 3.0)
		previous = point
		has_previous = true


func _draw_regions() -> void:
	for region in _regions:
		var point := _project(region)
		var color := Color(0.7, 0.9, 0.7)
		if String(region["name"]) == _current_region:
			color = Color(1.0, 0.3, 0.3)
		draw_circle(point, POINT_RADIUS, color)
		draw_string(ThemeDB.fallback_font, point + Vector2(7.0, 4.0), String(region["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	if not has_official_outlines():
		draw_string(ThemeDB.fallback_font, Vector2(8.0, size.y - 8.0), "Silhouette approximative : ajoutez data/madagascar_adm1.geojson pour les contours officiels", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.YELLOW)


func _find(region_name: String) -> Dictionary:
	for region in _regions:
		if String(region["name"]) == region_name:
			return region
	return {}


func _project(region: Dictionary) -> Vector2:
	var coords: Dictionary = region["coords"]
	return _to_screen(float(coords["lon"]), float(coords["lat"]))


func _to_screen(lon: float, lat: float) -> Vector2:
	var mid_lat := deg_to_rad((LAT_MIN + LAT_MAX) * 0.5)
	var world_width := (LON_MAX - LON_MIN) * cos(mid_lat)
	var world_height := LAT_MAX - LAT_MIN
	var scale_factor := minf(size.x / world_width, size.y / world_height) * 0.95
	var offset := Vector2((size.x - world_width * scale_factor) * 0.5, (size.y - world_height * scale_factor) * 0.5)
	var x := (lon - LON_MIN) * cos(mid_lat) * scale_factor
	var y := (LAT_MAX - lat) * scale_factor
	return offset + Vector2(x, y)


func _load_polygons() -> Array:
	var result: Array = []
	if not FileAccess.file_exists(DATA_PATH):
		return result
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not (parsed is Dictionary):
		return result
	for feature in parsed["features"]:
		var properties: Dictionary = feature["properties"]
		var region_name := String(properties.get("shapeName", properties.get("name", "")))
		var geometry: Dictionary = feature["geometry"]
		var polygons: Array = []
		if String(geometry["type"]) == "Polygon":
			polygons = [geometry["coordinates"]]
		elif String(geometry["type"]) == "MultiPolygon":
			polygons = geometry["coordinates"]
		var rings: Array = []
		for polygon in polygons:
			rings.append(polygon[0])
		if SPLIT_REGIONS.has(region_name):
			for part in SPLIT_REGIONS[region_name]:
				result.append({"name": part, "rings": rings})
		else:
			result.append({"name": NAME_ALIASES.get(region_name, region_name), "rings": rings})
	return result
