class_name Traffic
extends Node3D

var _material_cache: Dictionary = {}

const CAR_COUNT := 10
const PEDESTRIAN_COUNT := 14
const LANE_OFFSET := 2.5
const SIDEWALK_X := 7.2
const WRAP_MARGIN := 40.0
const CLOTHING_COLORS := [
	Color(0.2, 0.3, 0.6), Color(0.9, 0.6, 0.2), Color(0.8, 0.2, 0.3),
	Color(0.3, 0.6, 0.4), Color(0.95, 0.95, 0.9), Color(0.3, 0.3, 0.3),
]

var _length := 0.0
var _path: RoadPath
var _vehicles: Array = []
var _walkers: Array = []


func build(length: float, path: RoadPath = null) -> void:
	_length = length
	_path = path
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for index in range(CAR_COUNT):
		var direction := 1.0 if index % 2 == 0 else -1.0
		var car := _make_car(rng)
		var along := rng.randf_range(0.0, length)
		car.rotation_degrees = Vector3(0.0, 0.0 if direction < 0.0 else 180.0, 0.0)
		add_child(car)
		var entry := {"node": car, "speed": rng.randf_range(10.0, 18.0) * direction, "s": along, "lateral": LANE_OFFSET * direction, "yaw": 0.0 if direction < 0.0 else PI}
		_vehicles.append(entry)
		_place(entry)
	for _index in range(PEDESTRIAN_COUNT):
		var walker := _make_person(rng)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var along := rng.randf_range(0.0, length)
		add_child(walker)
		var entry := {"node": walker, "speed": rng.randf_range(0.8, 1.6) * (1.0 if rng.randf() < 0.5 else -1.0), "s": along, "lateral": SIDEWALK_X * side, "yaw": 0.0}
		_walkers.append(entry)
		_place(entry)


func _process(delta: float) -> void:
	for vehicle in _vehicles:
		vehicle["s"] = _wrapped(float(vehicle["s"]) + float(vehicle["speed"]) * delta)
		_place(vehicle)
	for walker in _walkers:
		walker["s"] = _wrapped(float(walker["s"]) + float(walker["speed"]) * delta)
		_place(walker)


func _wrapped(along: float) -> float:
	var period := _length + WRAP_MARGIN * 2.0
	if along > _length + WRAP_MARGIN:
		return along - period
	if along < -WRAP_MARGIN:
		return along + period
	return along


func _place(entry: Dictionary) -> void:
	var node: Node3D = entry["node"]
	if _path == null:
		node.position = Vector3(float(entry["lateral"]), 0.0, -float(entry["s"]))
		return
	node.transform = _path.pose(float(entry["s"]), float(entry["lateral"]), 0.0, float(entry["yaw"]))


static var _car_prototypes: Dictionary = {}
static var _person_prototypes: Dictionary = {}


static func car_prototype(vehicle_id: String) -> Node3D:
	if not _car_prototypes.has(vehicle_id):
		var prototype := Node3D.new()
		var model := Node3D.new()
		model.rotation_degrees.y = 180.0
		prototype.add_child(model)
		VehicleBuilder.build(model, vehicle_id)
		_car_prototypes[vehicle_id] = prototype
	return _car_prototypes[vehicle_id]


func _make_car(rng: RandomNumberGenerator) -> Node3D:
	var vehicles: Array = GameData.vehicles()
	var vehicle_id := String(vehicles[rng.randi_range(0, vehicles.size() - 1)]["id"])
	return car_prototype(vehicle_id).duplicate()

func _make_person(rng: RandomNumberGenerator) -> Node3D:
	var clothing: Color = CLOTHING_COLORS[rng.randi() % CLOTHING_COLORS.size()]
	var key := clothing.to_html()
	if not _person_prototypes.has(key):
		_person_prototypes[key] = _build_person(clothing)
	return _person_prototypes[key].duplicate()


func _build_person(clothing: Color) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.3
	capsule.height = 1.7
	body.mesh = capsule
	body.material_override = _material(clothing)
	body.position = Vector3(0.0, 0.95, 0.0)
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.2
	sphere.height = 0.4
	head.mesh = sphere
	head.material_override = _material(Color(0.55, 0.36, 0.22))
	head.position = Vector3(0.0, 1.9, 0.0)
	root.add_child(head)
	return root


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	parent.add_child(mesh_instance)


func _material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _material_cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_material_cache[key] = material
	return _material_cache[key]
