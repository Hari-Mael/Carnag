class_name Traffic
extends Node3D

const CAR_COUNT := 10
const PEDESTRIAN_COUNT := 14
const LANE_OFFSET := 2.5
const SIDEWALK_X := 7.2
const WRAP_MARGIN := 40.0
const POUSSE_X := 5.7
const POUSSE_RANGE := 55.0

var _path: RoadPath
var _movers: Array = []


func build(path: RoadPath) -> void:
	_path = path
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for index in range(CAR_COUNT):
		var direction := 1.0 if index % 2 == 0 else -1.0
		_add_mover(_make_car(rng), rng.randf_range(0.0, path.length), LANE_OFFSET * direction, rng.randf_range(10.0, 18.0) * direction, 0.0 if direction < 0.0 else PI)
	for _index in range(PEDESTRIAN_COUNT):
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var walker := _make_person(rng)
		_add_mover(walker, rng.randf_range(0.0, path.length), SIDEWALK_X * side, rng.randf_range(0.8, 1.6) * (1.0 if rng.randf() < 0.5 else -1.0), 0.0)
		_movers.back()["yaw"] = 0.0 if float(_movers.back()["speed"]) > 0.0 else PI
		_movers.back()["legs"] = RoadsideKit.body_of(walker.get_node("Walker"))


func _add_mover(node: Node3D, s: float, lateral: float, speed: float, yaw: float) -> void:
	add_child(node)
	var mover := {"node": node, "s": s, "lateral": lateral, "speed": speed, "yaw": yaw}
	_movers.append(mover)
	_place(mover)


func _process(delta: float) -> void:
	for mover in _movers:
		mover["s"] = wrapf(float(mover["s"]) + float(mover["speed"]) * delta, mover.get("from", -WRAP_MARGIN), mover.get("to", _path.length + WRAP_MARGIN))
		_place(mover)
		if mover.has("legs"):
			People.walk(mover["legs"], Time.get_ticks_msec() * 0.001)


func _place(mover: Dictionary) -> void:
	(mover["node"] as Node3D).transform = _path.pose(float(mover["s"]), float(mover["lateral"]), 0.06, float(mover["yaw"]))


static var _car_prototypes: Dictionary = {}


static func car_prototype(vehicle_id: String) -> Node3D:
	if not _car_prototypes.has(vehicle_id):
		var car := Node3D.new()
		var model := Node3D.new()
		model.rotation_degrees.y = 180.0
		car.add_child(model)
		VehicleBuilder.build(model, vehicle_id)
		_car_prototypes[vehicle_id] = car
	return _car_prototypes[vehicle_id]


func _make_car(rng: RandomNumberGenerator) -> Node3D:
	var vehicles: Array = GameData.vehicles()
	return car_prototype(String(vehicles[rng.randi_range(0, vehicles.size() - 1)]["id"])).duplicate()

func _make_person(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var carry: String = ["", "", "basket", "bag", "sack"][rng.randi() % 5]
	RoadsideKit.person(root, Vector3.ZERO, 180.0, rng, carry).name = "Walker"
	return root


func add_pousse(centre_s: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(centre_s)
	for index in range(4):
		var side := 1.0 if index % 2 == 0 else -1.0
		var root := Node3D.new()
		var cart := RoadsideKit.pousse_pousse(root, Vector3.ZERO, 180.0, rng)
		_add_mover(root, centre_s + rng.randf_range(-POUSSE_RANGE, POUSSE_RANGE), side * POUSSE_X, side * rng.randf_range(1.2, 2.0), 0.0 if side > 0.0 else PI)
		_movers.back()["from"] = centre_s - POUSSE_RANGE
		_movers.back()["to"] = centre_s + POUSSE_RANGE
		_movers.back()["legs"] = RoadsideKit.body_of(cart.get_node("Puller"))
