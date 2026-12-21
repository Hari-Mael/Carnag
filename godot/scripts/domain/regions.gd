class_name Regions
extends RefCounted

const DIRECTORY := "res://data/regions"

static var _cache: Array = []


static func all() -> Array:
	if _cache.is_empty():
		_cache = _load_all()
	return _cache


static func by_name(region_name: String) -> Dictionary:
	for region in all():
		if String(region["name"]) == region_name:
			return region
	return {}


static func _load_all() -> Array:
	var loaded: Array = []
	var dir := DirAccess.open(DIRECTORY)
	if dir == null:
		push_error("Dossier des régions introuvable : %s" % DIRECTORY)
		return loaded
	for file_name in dir.get_files():
		if not file_name.ends_with(".json"):
			continue
		var text := FileAccess.get_file_as_string("%s/%s" % [DIRECTORY, file_name])
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary:
			loaded.append(parsed)
	loaded.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	return loaded
