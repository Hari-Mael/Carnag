class_name GameData
extends RefCounted

const STARTING_ARIARY := 1000000
const CONTROL_FEE := 25000
const COOPERATIVE_FEE := 15000
const FUEL_PRICE_PER_PERCENT := 1500
const REPAIR_PRICE_PER_PERCENT := 2000
const GAUGE_MAX := 100.0
const ARRIVAL_TOLERANCE_KM := 0.01
const DEFAULT_SPEED_KMH := 50.0
const REPAIR_SPEED_PERCENT_PER_HOUR := 25.0
const REPAIR_RECOVERY_PERCENT := 30.0
const BREAKDOWN_HEALTH_THRESHOLD := 60.0
const BREAKDOWN_CHANCE := 0.25
const MAX_BOOKING_DAYS := 30
const RAINY_SEASON_RAIN_CHANCE := 0.6
const DRY_SEASON_RAIN_CHANCE := 0.05
const RAINY_SEASON_FOG_CHANCE := 0.1
const DRY_SEASON_FOG_CHANCE := 0.35
const CYCLONE_PEAK_CHANCE := 0.08
const CYCLONE_WAIT_MIN_HOURS := 6.0
const CYCLONE_WAIT_MAX_HOURS := 24.0
const RAINY_SEASON_MONTHS := [11, 12, 1, 2, 3, 4]
const CYCLONE_PEAK_MONTHS := [1, 2, 3]
const SECURITY_INCIDENT_PER_KM := 0.0005
const SECURITY_WAIT_ESCORTED_MIN_HOURS := 1.0
const SECURITY_WAIT_ESCORTED_MAX_HOURS := 2.0
const SECURITY_WAIT_UNESCORTED_MIN_HOURS := 4.0
const SECURITY_WAIT_UNESCORTED_MAX_HOURS := 8.0
const SECURITY_ESCORT_FEE := 20000


static func vehicles() -> Array:
	return [
		{"id": "mercedes-sprinter", "name": "Mercedes Sprinter", "capacity": 18, "speed": 1.0, "fuel": 1.0},
		{"id": "mazda-tct", "name": "Mazda TCT", "capacity": 15, "speed": 1.0, "fuel": 0.95},
		{"id": "hyundai-county", "name": "Hyundai County", "capacity": 18, "speed": 0.9, "fuel": 1.2},
		{"id": "renault-master", "name": "Renault Master", "capacity": 9, "speed": 1.05, "fuel": 0.9},
		{"id": "mazda-bt50", "name": "Mazda BT-50 4x4", "capacity": 5, "speed": 1.0, "fuel": 1.15},
		{"id": "kia-carnival", "name": "Kia Carnival", "capacity": 7, "speed": 1.0, "fuel": 1.05},
		{"id": "chevrolet-camaro-noire", "name": "Chevrolet Camaro noire", "capacity": 4, "speed": 1.15, "fuel": 1.1},
		{"id": "chevrolet-camaro-jaune", "name": "Chevrolet Camaro jaune", "capacity": 4, "speed": 1.15, "fuel": 1.1},
		{"id": "chevrolet-camaro-turquoise", "name": "Chevrolet Camaro turquoise", "capacity": 4, "speed": 1.18, "fuel": 1.15},
		{"id": "chevrolet-camaro-grise", "name": "Chevrolet Camaro Racing grise", "capacity": 4, "speed": 1.22, "fuel": 1.25},
		{"id": "chevrolet-camaro-blanche", "name": "Chevrolet Camaro blanche", "capacity": 4, "speed": 1.15, "fuel": 1.1},
		{"id": "chevrolet-camaro-bleue", "name": "Chevrolet Camaro Cup bleue", "capacity": 4, "speed": 1.25, "fuel": 1.3},
		{"id": "chevrolet-camaro-orange", "name": "Chevrolet Camaro berline orange", "capacity": 4, "speed": 1.12, "fuel": 1.15},
		{"id": "tuk-tuk", "name": "Tuk-tuk", "capacity": 3, "speed": 0.36, "fuel": 0.55},
		{"id": "bajaj", "name": "Bajaj", "capacity": 3, "speed": 0.36, "fuel": 0.6},
	]


static func road_traffic() -> Array:
	return [
		{"name": "Sprinter Cotrans", "type": "sprinter", "label": "Sprinter", "speed": 70.0, "delay": 0.05},
		{"name": "Camion Semi-Remorque", "type": "semi", "label": "Camion semi-remorque", "speed": 40.0, "delay": 0.1},
		{"name": "4x4 Fanjakana", "type": "suv", "label": "4x4", "speed": 85.0, "delay": 0.0},
		{"name": "Sarety Omby", "type": "zebu", "label": "Charrette à zébu", "speed": 5.0, "delay": 0.25},
	]


static func is_rainy_season(month: int) -> bool:
	return RAINY_SEASON_MONTHS.has(month)


static func is_cyclone_peak(month: int) -> bool:
	return CYCLONE_PEAK_MONTHS.has(month)


static func weather(id: String) -> Dictionary:
	match id:
		"rain":
			return {"id": "rain", "label": "Pluie", "speed": 0.8, "fuel": 1.1, "breakdown": 1.2}
		"fog":
			return {"id": "fog", "label": "Brouillard", "speed": 0.7, "fuel": 1.05, "breakdown": 1.0}
		"cyclone":
			return {"id": "cyclone", "label": "Cyclone / forte tempête", "speed": 0.4, "fuel": 1.3, "breakdown": 1.5}
		_:
			return {"id": "clear", "label": "Ciel dégagé", "speed": 1.0, "fuel": 1.0, "breakdown": 1.0}


static func road_condition(id: String) -> Dictionary:
	match id:
		"bumpy":
			return {"label": "Route cahoteuse", "damage": 1.4, "fuel": 1.2}
		"potholes":
			return {"label": "Nids-de-poule", "damage": 2.8, "fuel": 1.5}
		"muddy":
			return {"label": "Boue", "damage": 2.2, "fuel": 2.0}
		_:
			return {"label": "Goudron", "damage": 0.5, "fuel": 1.0}


static func purchase_label(id: String) -> String:
	match id:
		"mobile":
			return "Mobile Money en ligne"
		"car":
			return "Auprès du car"
		_:
			return "Guichet de la gare"


static func purchase_methods() -> Array:
	return ["guichet", "mobile", "car"]


static func circuits() -> Array:
	var forward := _forward_circuits()
	var result := forward.duplicate(true)
	for circuit in forward:
		result.append(_reversed_circuit(circuit))
	return result


static func _reversed_circuit(circuit: Dictionary) -> Dictionary:
	var cities: Array = circuit["cities"]
	var total := float(cities[cities.size() - 1]["km"])
	var reversed_cities: Array = []
	for index in range(cities.size() - 1, -1, -1):
		var city: Dictionary = cities[index].duplicate(true)
		city["km"] = total - float(cities[index]["km"])
		reversed_cities.append(city)
	var copy: Dictionary = circuit.duplicate(true)
	var title := String(circuit["name"]).get_slice(" (", 0)
	copy["id"] = String(circuit["id"]) + "-retour"
	copy["name"] = "%s (%s - %s)" % [title, String(reversed_cities[0]["name"]), String(reversed_cities[reversed_cities.size() - 1]["name"])]
	copy["departure"] = String(circuit["arrival"])
	copy["arrival"] = String(circuit["departure"])
	copy["cities"] = reversed_cities
	return copy


static func _forward_circuits() -> Array:
	return [
		{
			"id": "rn7-sud",
			"name": "RN7 (Antananarivo - Toliara)",
			"departure": "Fasan'ny Karana, Sud (Andoharanofotsy)",
			"arrival": "Gare routière de Toliara",
						"cities": [
				_city("Antananarivo", "Analamanga", 0.0, 0.0, 0, "tarmac", false, true),
				_city("Ambatolampy", "Vakinankaratra", 69.0, 1.0, 0, "bumpy"),
				_city("Ambohibary", "Vakinankaratra", 133.0, 2.0, 0, "bumpy"),
				_city("Antsirabe", "Vakinankaratra", 170.0, 3.5, 25000, "bumpy", true, true),
				_city("Ambositra", "Amoron'i Mania", 259.0, 5.5, 40000, "potholes"),
				_city("Ivato", "Amoron'i Mania", 274.0, 6.0, 0, "tarmac"),
				_city("Ambohimahasoa", "Haute Matsiatra", 352.0, 7.5, 0, "potholes"),
				_city("Alakamisy Ambohimaha", "Haute Matsiatra", 386.0, 8.0, 0, "tarmac"),
				_city("Fianarantsoa", "Haute Matsiatra", 412.0, 9.0, 60000, "muddy", true, true, false, true),
				_city("Ambalavao", "Haute Matsiatra", 462.0, 10.5, 0, "tarmac", false, false, false, true),
				_city("Zazafotsy", "Ihorombe", 586.0, 12.5, 0, "tarmac", false, false, false, true),
				_city("Ihosy", "Ihorombe", 604.0, 13.5, 90000, "tarmac", true, true, false, true),
				_city("Ranohira", "Ihorombe", 697.0, 15.0, 0, "tarmac", false, false, false, true),
				_city("Ilakaka", "Ihorombe", 745.0, 16.0, 0, "tarmac", false, false, false, true),
				_city("Sakaraha", "Atsimo-Andrefana", 793.0, 17.5, 0, "tarmac", false, false, false, true),
				_city("Andranovory", "Atsimo-Andrefana", 880.0, 19.5, 0, "potholes", false, false, false, true),
				_city("Toliara", "Atsimo-Andrefana", 923.0, 21.0, 100000, "tarmac", false, true, false, true),
			],
		},
		{
			"id": "rn2-est",
			"name": "RN2 (Antananarivo - Toamasina)",
			"departure": "Ampasampito, Est",
			"arrival": "Gare routière de Toamasina",
			"cities": [
				_city("Antananarivo", "Analamanga", 0.0, 0.0, 0, "tarmac", false, true),
				_city("Moramanga", "Alaotra-Mangoro", 110.0, 2.5, 10000, "tarmac", true, true),
				_city("Brickaville", "Atsinanana", 280.0, 5.0, 18000, "bumpy"),
				_city("Toamasina", "Atsinanana", 369.0, 7.0, 25000, "tarmac", true, true),
			],
		},
		{
			"id": "rn4-nord",
			"name": "RN4 (Antananarivo - Mahajanga)",
			"departure": "Ambodivona, Nord",
			"arrival": "Avenue du 14 Octobre 1960 (Mahajanga)",
			"cities": [
				_city("Antananarivo", "Analamanga", 0.0, 0.0, 0, "tarmac", false, true),
				_city("Maevatanana", "Betsiboka", 330.0, 6.0, 35000, "bumpy", true, true),
				_city("Mahajanga", "Boeny", 570.0, 11.0, 65000, "potholes", true, true),
			],
		},
		{
			"id": "rn13-tolagnaro",
			"name": "RN7 / RN13 (Antananarivo - Tolagnaro)",
			"departure": "Fasan'ny Karana, Sud (Andoharanofotsy)",
			"arrival": "Gare routière de Tolagnaro",
			"cities": [
				_city("Antananarivo", "Analamanga", 0.0, 0.0, 0, "tarmac", false, true),
				_city("Fianarantsoa", "Haute Matsiatra", 410.0, 9.0, 60000, "muddy", true, true),
				_city("Ihosy", "Ihorombe", 600.0, 13.5, 90000, "tarmac", true, true, true, true),
				_city("Betroka", "Ihorombe", 718.0, 18.0, 115000, "potholes", true, true, true, true),
				_city("Ambovombe", "Androy", 981.0, 27.0, 135000, "muddy", true, true, true, true),
				_city("Tolagnaro (Fort-Dauphin)", "Anosy", 1095.0, 28.5, 150000, "tarmac", true, true),
			],
		},
	]


static func _city(
	city_name: String,
	region: String,
	km: float,
	hours: float,
	price: int,
	condition: String,
	control: bool = false,
	coop: bool = false,
	overnight: bool = false,
	alert: bool = false
) -> Dictionary:
	return {
		"alert": alert,
		"name": city_name,
		"region": region,
		"km": km,
		"hours": hours,
		"price": price,
		"condition": condition,
		"control": control,
		"coop": coop,
		"overnight": overnight,
	}
