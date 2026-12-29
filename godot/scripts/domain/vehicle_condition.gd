class_name VehicleCondition
extends RefCounted

const PART_NAMES := ["Moteur", "Huile", "Freins", "Pneus", "Batterie", "Refroidissement", "Embrayage", "Suspension"]
const WEAR_PER_KM := {
	"Moteur": 0.012, "Huile": 0.03, "Freins": 0.015, "Pneus": 0.02,
	"Batterie": 0.008, "Refroidissement": 0.014, "Embrayage": 0.012, "Suspension": 0.016,
}
const ROAD_SENSITIVE := ["Pneus", "Suspension"]
const FUEL_TYPES := {
	"gasoil": {"label": "Gasoil", "reservoir": 300, "conso": 1.0, "prix_pour_cent": 1500},
	"essence": {"label": "Essence", "reservoir": 200, "conso": 1.15, "prix_pour_cent": 1700},
}

var _parts: Dictionary = {}


func _init() -> void:
	for part in PART_NAMES:
		_parts[part] = GameData.GAUGE_MAX


static func fuel_label(fuel_type: String) -> String:
	return String(FUEL_TYPES[fuel_type]["label"])


static func fuel_consumption(fuel_type: String) -> float:
	return float(FUEL_TYPES[fuel_type]["conso"])


static func fuel_price_per_percent(fuel_type: String) -> int:
	return int(FUEL_TYPES[fuel_type]["prix_pour_cent"])


static func fuel_types() -> Array:
	return FUEL_TYPES.keys()


func part(part_name: String) -> float:
	return float(_parts[part_name])


func parts() -> Dictionary:
	return _parts.duplicate()


func average() -> float:
	var total := 0.0
	for part_name in PART_NAMES:
		total += float(_parts[part_name])
	return total / float(PART_NAMES.size())


func missing_percent() -> float:
	return GameData.GAUGE_MAX - average()


func worst_part() -> String:
	var worst: String = PART_NAMES[0]
	for part_name in PART_NAMES:
		if float(_parts[part_name]) < float(_parts[worst]):
			worst = part_name
	return worst


func wear(distance_km: float, road_damage: float) -> void:
	if distance_km <= 0.0:
		return
	for part_name in PART_NAMES:
		var factor := road_damage if ROAD_SENSITIVE.has(part_name) else 1.0
		var amount := float(WEAR_PER_KM[part_name]) * distance_km * factor
		_parts[part_name] = clampf(float(_parts[part_name]) - amount, 0.0, GameData.GAUGE_MAX)


func repair(amount: float) -> float:
	var remaining := maxf(0.0, amount)
	var repaired := 0.0
	while remaining > 0.0:
		var worst := worst_part()
		var room := GameData.GAUGE_MAX - float(_parts[worst])
		if room <= 0.0:
			break
		var step := minf(room, remaining)
		_parts[worst] = float(_parts[worst]) + step
		remaining -= step
		repaired += step
	return repaired
