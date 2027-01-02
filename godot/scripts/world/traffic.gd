class_name Traffic
extends Node3D

signal player_hit

const CAR_COUNT := 12
const LANE_CHANGE_SPEED := 2.5
const RECYCLE_REACH := 420.0
const PLAYER_HALF_LENGTH := 2.5
const HIT_COOLDOWN := 3.0
const PEDESTRIAN_COUNT := 14
const LANE_OFFSET := 2.5
const SIDEWALK_X := 7.2
const WRAP_MARGIN := 40.0
const POUSSE_X := 5.7
const POUSSE_RANGE := 55.0

var _path: RoadPath
var _movers: Array = []
var _cars: Array[TrafficCar] = []
var _player_s := 0.0
var _player_lateral := 0.0
var _player_speed := 0.0
var _player_active := false
var _cooldown := 0.0


func build(path: RoadPath) -> void:
	_path = path
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for index: int in range(CAR_COUNT):
		_add_car(rng, index)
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
	_cooldown = maxf(_cooldown - delta, 0.0)
	for car: TrafficCar in _cars:
		_drive_car(car, delta)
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


func set_player(s: float, lateral: float, speed: float, active: bool) -> void:
	_player_s = s
	_player_lateral = lateral
	_player_speed = speed
	_player_active = active


func _add_car(rng: RandomNumberGenerator, index: int) -> void:
	var car := TrafficCar.new()
	car.direction = 1.0 if index % 2 == 0 else -1.0
	var vehicles: Array = GameData.vehicles()
	if index % 4 == 0 or index % 4 == 3:
		car.node = TrafficModels.truck()
		car.half_length = 5.8
		car.desired = rng.randf_range(5.0, 6.0)
	elif index % 3 == 0:
		car.node = TrafficModels.loaded("mercedes-sprinter")
		car.desired = rng.randf_range(7.5, 9.0)
	else:
		var vehicle_id := String(vehicles[rng.randi_range(0, vehicles.size() - 1)]["id"])
		car.node = car_prototype(vehicle_id).duplicate() as Node3D
		car.desired = rng.randf_range(9.0, 12.0)
	car.speed = car.desired
	car.lateral = LANE_OFFSET * car.direction
	car.s = 60.0 + float(index) * 55.0
	add_child(car.node)
	_cars.append(car)
	_place_car(car)


func _drive_car(car: TrafficCar, delta: float) -> void:
	var lane := LANE_OFFSET * car.direction
	var leader_gap := INF
	var leader_speed := car.desired
	var oncoming_gap := INF
	for other: TrafficCar in _cars:
		if other == car:
			continue
		var gap := (other.s - car.s) * car.direction
		var clear := gap - car.half_length - other.half_length
		if other.direction != car.direction and gap > 0.0:
			oncoming_gap = minf(oncoming_gap, gap)
		if gap > 0.0 and absf(other.lateral - car.lateral) < TrafficRules.CAR_WIDTH and clear < leader_gap:
			leader_gap = maxf(clear, 0.0)
			leader_speed = other.speed * other.direction * car.direction
	if _player_active:
		var gap := (_player_s - car.s) * car.direction
		var clear := gap - car.half_length - PLAYER_HALF_LENGTH
		if gap > 0.0 and absf(_player_lateral - car.lateral) < TrafficRules.CAR_WIDTH and clear < leader_gap:
			leader_gap = maxf(clear, 0.0)
			leader_speed = _player_speed * car.direction
		if gap > 0.0 and car.direction < 0.0:
			oncoming_gap = minf(oncoming_gap, gap)
	if car.overtaking:
		if TrafficRules.must_abort(oncoming_gap) or not _is_blocked_in_lane(car, lane):
			car.overtaking = false
	elif leader_gap < TrafficRules.REACTION_GAP and leader_speed < car.desired - 1.0 and TrafficRules.can_overtake(oncoming_gap):
		car.overtaking = true
	var target := -lane if car.overtaking else lane
	car.lateral = move_toward(car.lateral, target, LANE_CHANGE_SPEED * delta)
	car.speed = TrafficRules.follow_speed(car.desired, leader_gap, leader_speed)
	car.s = wrapf(car.s + car.speed * car.direction * delta, -WRAP_MARGIN, _path.length + WRAP_MARGIN)
	_recycle(car)
	_place_car(car)
	_check_hit(car)


func _is_blocked_in_lane(car: TrafficCar, lane: float) -> bool:
	for other: TrafficCar in _cars:
		var gap := (other.s - car.s) * car.direction
		if other != car and other.direction == car.direction and absf(other.lateral - lane) < TrafficRules.CAR_WIDTH and gap > -12.0 and gap < TrafficRules.REACTION_GAP:
			return true
	return _player_active and car.direction > 0.0 and absf(_player_s - car.s) < TrafficRules.REACTION_GAP and absf(_player_lateral - lane) < TrafficRules.CAR_WIDTH


func _recycle(car: TrafficCar) -> void:
	if not _player_active or absf(car.s - _player_s) <= RECYCLE_REACH:
		return
	var ahead := _player_s + RECYCLE_REACH - 40.0 - float(_cars.find(car)) * 18.0
	if ahead < _path.length:
		car.s = ahead
		car.overtaking = false
		car.lateral = LANE_OFFSET * car.direction


func _check_hit(car: TrafficCar) -> void:
	if not _player_active or _cooldown > 0.0:
		return
	if TrafficRules.collides(car.s - _player_s, car.lateral - _player_lateral, car.half_length + PLAYER_HALF_LENGTH):
		_cooldown = HIT_COOLDOWN
		car.s += 40.0
		player_hit.emit()


func _place_car(car: TrafficCar) -> void:
	car.node.transform = _path.pose(car.s, car.lateral, 0.06, 0.0 if car.direction < 0.0 else PI)
