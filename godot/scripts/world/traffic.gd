class_name Traffic
extends Node3D

const CAR_COUNT := 10
const PEDESTRIAN_COUNT := 14
const LANE_OFFSET := 2.5
const SIDEWALK_X := 7.2
const WRAP_MARGIN := 40.0
const CAR_COLORS := [
	Color(0.9, 0.9, 0.92), Color(0.15, 0.35, 0.8), Color(0.95, 0.75, 0.15),
	Color(0.2, 0.6, 0.3), Color(0.85, 0.2, 0.2), Color(0.1, 0.1, 0.12),
]
const CLOTHING_COLORS := [
	Color(0.2, 0.3, 0.6), Color(0.9, 0.6, 0.2), Color(0.8, 0.2, 0.3),
	Color(0.3, 0.6, 0.4), Color(0.95, 0.95, 0.9), Color(0.3, 0.3, 0.3),
]

var _length := 0.0
var _vehicles: Array = []
var _walkers: Array = []


func build(length: float) -> void:
	_length = length
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for index in range(CAR_COUNT):
		var direction := 1.0 if index % 2 == 0 else -1.0
		var car := _make_car(rng)
		car.position = Vector3(LANE_OFFSET * direction, 0.0, -rng.randf_range(0.0, length))
		car.rotation_degrees = Vector3(0.0, 0.0 if direction < 0.0 else 180.0, 0.0)
		add_child(car)
		_vehicles.append({"node": car, "speed": rng.randf_range(10.0, 18.0) * direction})
	for _index in range(PEDESTRIAN_COUNT):
		var walker := _make_person(rng)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		walker.position = Vector3(SIDEWALK_X * side, 0.0, -rng.randf_range(0.0, length))
		add_child(walker)
		_walkers.append({"node": walker, "speed": rng.randf_range(0.8, 1.6) * (1.0 if rng.randf() < 0.5 else -1.0)})


func _process(delta: float) -> void:
	for vehicle in _vehicles:
		var node: Node3D = vehicle["node"]
		node.position.z -= float(vehicle["speed"]) * delta
		_wrap(node)
	for walker in _walkers:
		var node: Node3D = walker["node"]
		node.position.z -= float(walker["speed"]) * delta
		_wrap(node)


func _wrap(node: Node3D) -> void:
	if node.position.z > WRAP_MARGIN:
		node.position.z -= _length + WRAP_MARGIN * 2.0
	elif node.position.z < -_length - WRAP_MARGIN:
		node.position.z += _length + WRAP_MARGIN * 2.0


func _make_car(rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	var body_color: Color = CAR_COLORS[rng.randi() % CAR_COLORS.size()]
	_add_box(root, Vector3(2.0, 0.9, 4.2), Vector3(0.0, 0.75, 0.0), body_color)
	_add_box(root, Vector3(1.8, 0.7, 2.2), Vector3(0.0, 1.45, -0.2), Color(0.18, 0.24, 0.3))
	for x in [-0.95, 0.95]:
		for z in [-1.4, 1.4]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.38
			cylinder.bottom_radius = 0.38
			cylinder.height = 0.3
			wheel.mesh = cylinder
			wheel.material_override = _material(Color(0.06, 0.06, 0.06))
			wheel.position = Vector3(x, 0.38, z)
			wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			root.add_child(wheel)
	return root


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
