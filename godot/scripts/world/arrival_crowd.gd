class_name ArrivalCrowd
extends Node3D

const SIZE := 9
const REACH := 24.0
const STOPPED_KMH := 4.0
const WALK_SPEED := 2.6
const CHATTER_SECONDS := 2.2
const ROLES := ["tray", "bag", "tray", "basket", "sign", "tray", "sack", "bag", "tray"]
const PORTER_CALLS := ["Entana, tompoko ?", "Ento aho ny entanao !", "Taxi ve ?"]

var _path: RoadPath
var _towns: Array = []
var _members: Array = []
var _town := -1
var _clock := 0.0
var _turn := 0


func build(path: RoadPath, cities: Array, km_to_world: float) -> void:
	_path = path
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for city in cities:
		var info: Dictionary = RoadsideBuilder.data()["towns"].get(String(city["name"]), {})
		if not info.is_empty():
			_towns.append({"s": float(city["km"]) * km_to_world, "calls": info["calls"]})
	for index in range(SIZE):
		var node := RoadsideKit.person(self, Vector3.ZERO, 0.0, rng, ROLES[index])
		var label := RoadsideKit.speech(node, "", Vector3(0, 2.3, 0))
		label.pixel_size = 0.006
		var side := -1.0 if index % 2 == 0 else 1.0
		_members.append({
			"node": node, "label": label, "side": side, "role": ROLES[index],
			"home": Vector2(side * rng.randf_range(7.2, 8.0), rng.randf_range(-9.0, 9.0)),
			"window": Vector2(side * rng.randf_range(1.9, 2.8), -3.0 + (index / 2) * 1.6),
			"at": Vector2.ZERO,
		})
	visible = false


func update(delta: float, bus_s: float, bus_lateral: float, speed_kmh: float) -> void:
	var nearest := _nearest_town(bus_s)
	if nearest != _town:
		_town = nearest
		for member in _members:
			member["at"] = member["home"]
	visible = _town >= 0
	if not visible:
		return
	var town: Dictionary = _towns[_town]
	var stopped := speed_kmh < STOPPED_KMH
	_clock += delta
	if _clock >= CHATTER_SECONDS:
		_clock = 0.0
		_turn += 1
	var calls: Array = town["calls"]
	for index in range(_members.size()):
		var member: Dictionary = _members[index]
		var home: Vector2 = member["home"]
		var target := home
		if stopped:
			var window: Vector2 = member["window"]
			target = Vector2(bus_lateral + window.x, bus_s - float(town["s"]) + window.y)
		var at: Vector2 = (member["at"] as Vector2).move_toward(target, WALK_SPEED * delta)
		member["at"] = at
		var facing: float = -float(member["side"]) * PI * 0.5
		var step: Vector2 = target - at
		var body := RoadsideKit.body_of(member["node"])
		if step.length() > 0.05:
			facing = atan2(step.x, -step.y)
			People.walk(body, Time.get_ticks_msec() * 0.001)
		else:
			People.rest(body, body.get_meta("pose"))
		(member["node"] as Node3D).transform = _path.pose(float(town["s"]) + at.y, at.x, 0.06, facing)
		var label: Label3D = member["label"]
		var pool: Array = PORTER_CALLS if member["role"] == "bag" else calls
		label.visible = stopped and (index + _turn) % 3 == 0
		label.text = String(pool[(index + _turn / 3) % pool.size()])


func _nearest_town(bus_s: float) -> int:
	for index in range(_towns.size()):
		if absf(float(_towns[index]["s"]) - bus_s) <= REACH:
			return index
	return -1
