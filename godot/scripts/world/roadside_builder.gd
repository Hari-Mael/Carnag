class_name RoadsideBuilder
extends Node3D

const DATA_PATH := "res://data/roadside.json"
const VILLAGE_X := 7.9
const CITY_X := 9.7
const SEASONS := {"litchi": [11, 12, 1], "mango": [10, 11, 12, 1]}
const OFF_SEASON := {"litchi": "banana", "mango": "fruit"}

static var _data := {}

var _month := 12


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return _data


func build(circuit_id: String, cities: Array, path: RoadPath, urban_names: Array, km_to_world: float, month: int) -> void:
	_month = month
	var rng := RandomNumberGenerator.new()
	for city in cities:
		var city_name := String(city["name"])
		var info: Dictionary = data()["towns"].get(city_name, {})
		if info.is_empty():
			continue
		rng.seed = hash(city_name)
		_town(info, -float(city["km"]) * km_to_world, urban_names.has(city_name), rng)
	for entry in data()["segments"].get(circuit_id, []):
		rng.seed = hash("%s %s" % [circuit_id, entry["km"]])
		var z := -float(entry["km"]) * km_to_world
		if entry["kind"] == "repair":
			_repair(entry, z, rng)
		else:
			_halt(entry, z, rng)
	path.bend(self)
	MeshBaker.bake(self)


func _in_season(goods: String) -> String:
	if SEASONS.has(goods) and not (SEASONS[goods] as Array).has(_month):
		return String(OFF_SEASON[goods])
	return goods


func _town(info: Dictionary, z: float, urban: bool, rng: RandomNumberGenerator) -> void:
	var x := CITY_X if urban else VILLAGE_X
	var goods: Array = info["goods"]
	var calls: Array = info["calls"]
	var offsets := [-19.0, -12.0, 2.0, 16.0] if urban else [-15.0, -9.0, -3.0, 5.0]
	var index := 0
	for side in [-1.0, 1.0]:
		for offset in offsets:
			_vendor_stall(Vector3(side * x, 0, z + offset), side, _in_season(String(goods[index % goods.size()])), String(calls[index % calls.size()]), index % 2 == 0, rng)
			index += 1
	RoadsideKit.panel(self, String(info["ad"]), Vector3(8.6, 0, z + 44.0), -12.0)
	_advertiser(Vector3(6.6, 0, z + 38.0), String(calls[0]), rng)
	_advertiser(Vector3(-6.6, 0, z + 30.0), String(calls[calls.size() - 1]), rng)
	for walker in range(10):
		var side := -1.0 if walker % 2 == 0 else 1.0
		var carry: String = ["basket", "", "sack", "bag", ""][walker % 5]
		RoadsideKit.person(self, Vector3(side * rng.randf_range(6.4, 7.4), 0, z + rng.randf_range(-22.0, 24.0)), rng.randf_range(0, 360), rng, carry)
	var extras: Array = info["extras"]
	if extras.has("station"):
		_station(z - 30.0, x, rng)
	if extras.has("zebus"):
		_zebu_market(Vector3(-15.0 if not urban else -6.9, 0, z + 34.0), rng)


func _vendor_stall(at: Vector3, side: float, goods: String, call: String, speaks: bool, rng: RandomNumberGenerator) -> void:
	var yaw := -90.0 * side
	RoadsideKit.stall(self, at, yaw, goods, rng)
	var seller := RoadsideKit.person(self, at + Vector3(side * 0.85, 0, rng.randf_range(-0.4, 0.4)), yaw, rng, "wave" if speaks else "")
	if speaks:
		RoadsideKit.speech(seller, call, Vector3(0, 2.75, 0))


func _advertiser(at: Vector3, call: String, rng: RandomNumberGenerator) -> void:
	var yaw := -65.0 if at.x > 0.0 else 65.0
	var caller := RoadsideKit.person(self, at, yaw, rng, "sign")
	WorldKit.box(caller, Vector3(0.8, 0.46, 0.04), Vector3(0, 1.22, 0.46), WorldKit.flat(Color("fdf6e0")))
	var board := WorldKit.text(caller, call, Vector3(0, 1.22, 0.49), 22, Color("8a1c10"))
	board.outline_size = 0
	board.pixel_size = minf(0.008, 0.74 / (call.length() * 22.0 * 0.6))
	RoadsideKit.speech(caller, call, Vector3(0, 2.45, 0))


func _station(z: float, x: float, rng: RandomNumberGenerator) -> void:
	var van := Node3D.new()
	van.position = Vector3(x + 0.6, 0, z)
	add_child(van)
	var size := VehicleBuilder.build(van, ["mercedes-sprinter", "mazda-tct", "renault-master"][rng.randi() % 3])
	for index in range(7):
		var colour: Color = RoadsideKit.CLOTHES[rng.randi() % RoadsideKit.CLOTHES.size()]
		WorldKit.box(van, Vector3(rng.randf_range(0.5, 1.1), rng.randf_range(0.25, 0.5), rng.randf_range(0.4, 0.7)), Vector3(rng.randf_range(-0.4, 0.4), size.y + 0.22, -1.6 + index * 0.52), WorldKit.flat(colour.darkened(0.2)))
	RoadsideKit.person(van, Vector3(0.1, size.y, 1.7), 180.0, rng, "bag")
	for index in range(5):
		RoadsideKit.person(self, Vector3(x - 1.4, 0, z - 3.0 + index * 1.4), 90.0 + rng.randf_range(-30, 30), rng, ["bag", "sack", "", "basket", "bag"][index])
	RoadsideKit.panel(self, "TAXI-BROUSSE\nGUICHET · COOPÉRATIVE", Vector3(x + 0.8, 0, z - 6.5), 0.0)


func _zebu_market(at: Vector3, rng: RandomNumberGenerator) -> void:
	var wood := WorldKit.flat(Color("6b4a2e"))
	var far_x := at.x - 7.0
	for index in range(5):
		var herd := VillageBuilder.new()
		herd.position = Vector3(far_x + rng.randf_range(0.0, 4.0), 0, at.z + index * 2.4)
		add_child(herd)
		herd._zebu(Vector3.ZERO, rng)
		if index % 2 == 0:
			RoadsideKit.person(self, Vector3(far_x + 5.4, 0, at.z + index * 2.4), -90.0, rng)
	for index in range(8):
		WorldKit.box(self, Vector3(0.14, 1.1, 0.14), Vector3(far_x + 4.8, 0.55, at.z - 1.0 + index * 1.7), wood)
	for level in [0.6, 1.0]:
		WorldKit.box(self, Vector3(0.08, 0.1, 12.0), Vector3(far_x + 4.8, level, at.z + 4.9), wood)


func _halt(entry: Dictionary, z: float, rng: RandomNumberGenerator) -> void:
	var goods: Array = entry["goods"]
	var calls: Array = entry["calls"]
	for index in range(6):
		var side := -1.0 if index % 2 == 0 else 1.0
		_vendor_stall(Vector3(side * VILLAGE_X, 0, z + (index - 2.5) * 4.2), side, _in_season(String(goods[index % goods.size()])), String(calls[index % calls.size()]), index % 3 == 0, rng)
	RoadsideKit.panel(self, String(entry["ad"]), Vector3(8.6, 0, z + 28.0), -12.0)
	_advertiser(Vector3(6.6, 0, z + 15.0), String(calls[0]), rng)
	_advertiser(Vector3(-6.6, 0, z - 13.0), String(calls[calls.size() - 1]), rng)


func _repair(entry: Dictionary, z: float, rng: RandomNumberGenerator) -> void:
	var earth := WorldKit.textured("soil", Color("8a4528"), 1.5)
	var calls: Array = entry["calls"]
	for index in range(7):
		var at := Vector3(rng.randf_range(-3.8, 3.8), 0.07, z + rng.randf_range(-9.0, 9.0))
		WorldKit.cylinder(self, 0.85, 0.5, 0.07, at, earth)
	for index in range(4):
		var side := -1.0 if index % 2 == 0 else 1.0
		var at := Vector3(side * 5.7, 0, z + (index - 1.5) * 5.0)
		var worker := RoadsideKit.person(self, at, -90.0 * side, rng, "sign" if index < 2 else "")
		WorldKit.cylinder(worker, 0.03, 0.03, 1.5, Vector3(0.3, 0.9, 0.3), WorldKit.flat(Color("6b4a2e")), Vector3(25, 0, 0))
		WorldKit.box(worker, Vector3(0.26, 0.3, 0.04), Vector3(0.3, 0.2, 0.62), WorldKit.flat(Color("55585e"), 0.4))
		WorldKit.sphere(self, 0.6, 0.55, at + Vector3(side * 1.2, 0.05, 1.2), earth)
		if index < calls.size():
			RoadsideKit.speech(worker, String(calls[index]), Vector3(0, 2.4, 0))
	RoadsideKit.panel(self, String(entry["ad"]), Vector3(8.4, 0, z + 26.0), -12.0)
