class_name TrafficModels
extends RefCounted


static func truck() -> Node3D:
	var root := Node3D.new()
	var red := WorldKit.flat(Color("b5452a"))
	var tarp := WorldKit.flat(Color("2f6b4f"))
	var dark := WorldKit.flat(Color("1b1b1d"))
	WorldKit.box(root, Vector3(2.4, 2.0, 2.0), Vector3(0.0, 1.7, -4.6), WorldKit.flat(Color("d8d4cc")))
	WorldKit.box(root, Vector3(2.2, 0.8, 0.1), Vector3(0.0, 2.2, -5.62), dark)
	for centre: float in [-1.4, 3.6]:
		WorldKit.box(root, Vector3(2.5, 1.2, 4.4), Vector3(0.0, 1.6, centre), red)
		WorldKit.box(root, Vector3(2.4, 0.9, 4.3), Vector3(0.0, 2.65, centre), tarp)
	for wheel: float in [-4.6, -2.6, -0.2, 2.6, 4.8]:
		WorldKit.box(root, Vector3(2.6, 1.0, 1.0), Vector3(0.0, 0.5, wheel), dark)
	return root


static func loaded(vehicle_id: String) -> Node3D:
	var car := Traffic.car_prototype(vehicle_id).duplicate() as Node3D
	var top := _top(car, Transform3D.IDENTITY)
	var colors: Array[Color] = [Color("3d5a3a"), Color("7a5230"), Color("2c4a7c"), Color("8a8578")]
	for index: int in range(4):
		var height := 0.35 + 0.12 * float(index % 2)
		WorldKit.box(car, Vector3(1.4, height, 0.8), Vector3(0.0, top + height * 0.5, -1.2 + 0.85 * float(index)), WorldKit.flat(colors[index]))
	return car


static func _top(node: Node3D, transform: Transform3D) -> float:
	var highest := 0.0
	var mesh := node as MeshInstance3D
	if mesh != null and mesh.mesh != null:
		highest = (transform * mesh.get_aabb()).end.y
	for child: Node in node.get_children():
		var part := child as Node3D
		if part != null:
			highest = maxf(highest, _top(part, transform * part.transform))
	return highest
