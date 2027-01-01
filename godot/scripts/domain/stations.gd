class_name Stations
extends RefCounted


static func all() -> Array:
	return [
		{
			"id": "fasan-ny-karana",
			"name": "Gare Fasan'ny Karana (Andoharanofotsy)",
			"note": "Gare du sud. RN7 et RN13 vers Antsirabe, Fianarantsoa, Ihosy, Toliara, Tolagnaro.",
			"circuits": ["rn7-sud", "rn13-tolagnaro"],
		},
		{
			"id": "fisandratana",
			"name": "Gare Fisandratana (Amoron'Akona, By-Pass)",
			"note": "Nouvelle gare ouverte en juin 2026. Coopératives de la RN7 et de la RN2.",
			"circuits": ["rn7-sud", "rn2-est"],
		},
		{
			"id": "ambodivona",
			"name": "Gare Ambodivona (Nord-Est)",
			"note": "Nord et est : RN4 vers Mahajanga, RN2 vers Toamasina et Moramanga.",
			"circuits": ["rn4-nord", "rn2-est"],
		},
		{
			"id": "ampasampito",
			"name": "Gare Ampasampito (Est)",
			"note": "Surtout la RN2 vers Moramanga et Toamasina.",
			"circuits": ["rn2-est"],
		},
		{
			"id": "maki",
			"name": "Gare Maki (Andohatapenaka)",
			"note": "Est et nord : Toamasina, Mahajanga.",
			"circuits": ["rn2-est", "rn4-nord"],
		},
	]


static func for_circuit(circuit_id: String) -> Array:
	if circuit_id.ends_with("-retour"):
		for circuit in GameData.circuits():
			if String(circuit["id"]) == circuit_id:
				return [{"id": circuit_id + "-gare", "name": String(circuit["departure"]), "circuits": [circuit_id]}]
		return []
	var result: Array = []
	for station in all():
		if (station["circuits"] as Array).has(circuit_id):
			result.append(station)
	return result
