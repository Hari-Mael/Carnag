class_name RoadBuilder
extends Node3D

var _material_cache: Dictionary = {}

const ROAD_WIDTH := 10.0
const SIDEWALK_WIDTH := 2.4
const SIDEWALK_HEIGHT := 0.2
const DASH_LENGTH := 3.0
const DASH_PERIOD := 6.0
const CURB_PERIOD := 4.0
const ROAD_COLOR := Color(0.27, 0.27, 0.3)
const SIDEWALK_COLOR := Color(0.82, 0.8, 0.74)
const CURB_RED := Color(0.85, 0.12, 0.12)
const CURB_WHITE := Color(0.96, 0.96, 0.94)
const LINE_WHITE := Color(0.95, 0.95, 0.9)


func build(length: float) -> void:
	var extended := length + 60.0
	var road_mesh := _add_box(Vector3(ROAD_WIDTH, 0.06, extended), Vector3(0.0, 0.03, -length * 0.5), ROAD_COLOR)
	road_mesh.material_override = SurfaceTextures.asphalt()
	for side in [-1.0, 1.0]:
		var sidewalk_x: float = side * (ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH * 0.5)
		var walk := _add_box(Vector3(SIDEWALK_WIDTH, SIDEWALK_HEIGHT, extended), Vector3(sidewalk_x, SIDEWALK_HEIGHT * 0.5, -length * 0.5), SIDEWALK_COLOR)
		walk.material_override = WorldKit.textured("paving", Color("8f8b84"), 2.4)
	_build_center_dashes(length)
	for side in [-1.0, 1.0]:
		_add_box(Vector3(0.15, 0.02, extended), Vector3(side * 4.55, 0.065, -length * 0.5), LINE_WHITE)
	_build_curbs(length)


func _build_center_dashes(length: float) -> void:
	var transforms: Array = []
	var z := 0.0
	while z > -length - 30.0:
		transforms.append(Transform3D(Basis(), Vector3(0.0, 0.07, z - DASH_LENGTH * 0.5)))
		z -= DASH_PERIOD
	_add_multimesh(transforms, Vector3(0.18, 0.02, DASH_LENGTH), LINE_WHITE)


func _build_curbs(length: float) -> void:
	var red_transforms: Array = []
	var white_transforms: Array = []
	var edge_x := ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH
	for side in [-1.0, 1.0]:
		var index := 0
		var z := 0.0
		while z > -length - 30.0:
			var pos := Vector3(side * edge_x, SIDEWALK_HEIGHT * 0.5 + 0.01, z - CURB_PERIOD * 0.5)
			var transform := Transform3D(Basis(), pos)
			if index % 2 == 0:
				red_transforms.append(transform)
			else:
				white_transforms.append(transform)
			index += 1
			z -= CURB_PERIOD
	_add_multimesh(red_transforms, Vector3(0.25, SIDEWALK_HEIGHT + 0.02, CURB_PERIOD), CURB_RED)
	_add_multimesh(white_transforms, Vector3(0.25, SIDEWALK_HEIGHT + 0.02, CURB_PERIOD), CURB_WHITE)


func _add_multimesh(transforms: Array, size: Vector3, color: Color) -> void:
	if transforms.is_empty():
		return
	var mesh := BoxMesh.new()
	mesh.size = size
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = _material(color)
	add_child(instance)


func _add_box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	add_child(mesh_instance)
	return mesh_instance


func _material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _material_cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_material_cache[key] = material
	return _material_cache[key]
