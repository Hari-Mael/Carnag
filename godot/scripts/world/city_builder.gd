class_name CityBuilder
extends Node3D

const BUILDING_COLORS := [
	Color(0.95, 0.88, 0.72), Color(0.88, 0.56, 0.42), Color(0.62, 0.78, 0.9),
	Color(0.96, 0.96, 0.92), Color(0.84, 0.74, 0.52), Color(0.58, 0.74, 0.55),
	Color(0.9, 0.72, 0.6), Color(0.7, 0.85, 0.88),
]
const PALM_SPACING := 14.0
const SIDEWALK_EDGE_X := 6.5
const WINDOW_COLOR := Color(0.2, 0.28, 0.36)


func build_city(city_name: String, z: float, important: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(city_name)
	var blocks := 7 if important else 3
	for side in [-1.0, 1.0]:
		for _block in range(blocks):
			_build_building(rng, side, z, important)
		for palm_index in range(-3, 4):
			_build_palm(rng, side * SIDEWALK_EDGE_X, z + palm_index * PALM_SPACING)
	if important:
		_build_checkpoint(z)
	_build_bus_shelter(z + 8.0)


func _build_building(rng: RandomNumberGenerator, side: float, z: float, important: bool) -> void:
	var width := rng.randf_range(7.0, 11.0)
	var depth := rng.randf_range(9.0, 16.0)
	var height := rng.randf_range(7.0, 24.0) if important else rng.randf_range(4.0, 9.0)
	var x := side * rng.randf_range(13.0, 20.0)
	var building_z := z + rng.randf_range(-45.0, 45.0)
	var color: Color = BUILDING_COLORS[rng.randi() % BUILDING_COLORS.size()]
	var body := _box(Vector3(width, height, depth), Vector3(x, height * 0.5, building_z), color)
	body.name = "Building"
	for floor_index in range(1, int(height / 3.0)):
		_box(Vector3(width + 0.05, 0.35, depth + 0.05), Vector3(x, floor_index * 3.0, building_z), color.darkened(0.12))
	for window_row in range(int(height / 3.0)):
		_box(Vector3(0.05, 1.2, depth * 0.8), Vector3(x - side * (width * 0.5 + 0.03), 1.6 + window_row * 3.0, building_z), WINDOW_COLOR)


func _build_palm(rng: RandomNumberGenerator, x: float, z: float) -> void:
	var height := rng.randf_range(6.0, 8.5)
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.22
	cylinder.bottom_radius = 0.32
	cylinder.height = height
	trunk.mesh = cylinder
	trunk.material_override = _material(Color(0.46, 0.33, 0.2))
	trunk.position = Vector3(x, height * 0.5, z)
	add_child(trunk)
	for leaf_index in range(6):
		var leaf := MeshInstance3D.new()
		var leaf_box := BoxMesh.new()
		leaf_box.size = Vector3(3.6, 0.12, 0.9)
		leaf.mesh = leaf_box
		leaf.material_override = _material(Color(0.2, 0.62, 0.25))
		leaf.position = Vector3(x, height + 0.1, z)
		leaf.rotation_degrees = Vector3(rng.randf_range(-15.0, 15.0), leaf_index * 60.0, rng.randf_range(-20.0, 20.0))
		leaf.translate_object_local(Vector3(0.0, 0.0, 1.5))
		add_child(leaf)


func _build_checkpoint(z: float) -> void:
	for side in [-1.0, 1.0]:
		_box(Vector3(0.15, 4.0, 0.15), Vector3(side * 8.0, 2.0, z), Color(0.2, 0.2, 0.22))
		var flag := _box(Vector3(0.1, 1.6, 1.6), Vector3(side * 8.0, 3.6, z), Color.WHITE)
		flag.material_override = _checker_material()


func _build_bus_shelter(z: float) -> void:
	_box(Vector3(3.2, 0.2, 2.2), Vector3(SIDEWALK_EDGE_X + 1.0, 2.6, z), Color(0.1, 0.5, 0.45))
	for post_z in [-0.9, 0.9]:
		_box(Vector3(0.12, 2.6, 0.12), Vector3(SIDEWALK_EDGE_X + 1.0, 1.3, z + post_z), Color(0.3, 0.3, 0.32))
	_box(Vector3(2.6, 0.12, 0.5), Vector3(SIDEWALK_EDGE_X + 1.0, 0.5, z), Color(0.55, 0.4, 0.25))


func _checker_material() -> StandardMaterial3D:
	var image := Image.create(4, 2, false, Image.FORMAT_RGB8)
	for x in range(4):
		for y in range(2):
			var is_black := (x + y) % 2 == 0
			image.set_pixel(x, y, Color(0.05, 0.05, 0.05) if is_black else Color(0.97, 0.97, 0.97))
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.uv1_scale = Vector3(4.0, 1.0, 1.0)
	return material


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	add_child(mesh_instance)
	return mesh_instance


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
