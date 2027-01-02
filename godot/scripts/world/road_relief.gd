class_name RoadRelief
extends RefCounted

const AMPLITUDE := 4.0
const PERIOD := 230.0
const CALM_NEAR := 30.0
const CALM_FAR := 80.0
const HAMLET_SPACING := 150.0


static func calm_points(cities: Array, km_to_world: float) -> PackedFloat32Array:
	var points := PackedFloat32Array()
	for index: int in range(cities.size()):
		var s := float(cities[index]["km"]) * km_to_world
		points.append(s)
		if index < cities.size() - 1:
			var next := float(cities[index + 1]["km"]) * km_to_world
			if next - s > HAMLET_SPACING:
				points.append((s + next) * 0.5)
	return points


static func height(s: float, calm: PackedFloat32Array) -> float:
	if calm.is_empty():
		return 0.0
	var nearest := INF
	for stop: float in calm:
		nearest = minf(nearest, absf(s - stop))
	var wave := 0.5 - 0.5 * cos(TAU * s / PERIOD)
	return AMPLITUDE * wave * smoothstep(CALM_NEAR, CALM_FAR, nearest)
