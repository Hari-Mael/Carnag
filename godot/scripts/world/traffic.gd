class_name Traffic
extends Node3D

const CAR_COUNT := 10
const PEDESTRIAN_COUNT := 14
const LANE_OFFSET := 2.5
const SIDEWALK_X := 7.2
const WRAP_MARGIN := 40.0
const CLOTHING_COLORS := [
	Color(0.2, 0.3, 0.6), Color(0.9, 0.6, 0.2), Color(0.8, 0.2, 0.3),
	Color(0.3, 0.6, 0.4), Color(0.95, 0.95, 0.9), Color(0.3, 0.3, 0.3),
]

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


func _add_mover(node: Node3D, s: float, lateral: float, speed: float, yaw: float) -> void:
	add_child(node)
	var mover := {"node": node, "s": s, "lateral": lateral, "speed": speed, "yaw": yaw}
	_movers.append(mover)
	_place(mover)


func _process(delta: float) -> void:
	for mover in _movers:
		mover["s"] = wrapf(float(mover["s"]) + float(mover["speed"]) * delta, -WRAP_MARGIN, _path.length + WRAP_MARGIN)
		_place(mover)


func _place(mover: Dictionary) -> void:
	(mover["node"] as Node3D).transform = _path.pose(float(mover["s"]), float(mover["lateral"]), 0.06, float(mover["yaw"]))


func _make_car(rng: RandomNumberGenerator) -> Node3D:
	var car := Node3D.new()
	var model := Node3D.new()
	model.rotation_degrees.y = 180.0
	car.add_child(model)
	var vehicles: Array = GameData.vehicles()
	VehicleBuilder.build(model, String(vehicles[rng.randi_range(0, vehicles.size() - 1)]["id"]))
	return car

func _make_person(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var clothing: Color = CLOTHING_COLORS[rng.randi() % CLOTHING_COLORS.size()]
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
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
