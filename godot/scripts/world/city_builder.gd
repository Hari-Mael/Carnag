class_name CityBuilder
extends Node3D

const FACADE_COLORS := [
	Color(0.95, 0.88, 0.72), Color(0.88, 0.56, 0.42), Color(0.62, 0.78, 0.9),
	Color(0.96, 0.96, 0.92), Color(0.84, 0.74, 0.52), Color(0.58, 0.74, 0.55),
	Color(0.9, 0.72, 0.6), Color(0.7, 0.85, 0.88),
]
const AWNING_COLORS := [
	Color(0.85, 0.2, 0.2), Color(0.2, 0.5, 0.85), Color(0.95, 0.75, 0.2), Color(0.2, 0.6, 0.35),
]
const ROOF_COLOR := Color(0.55, 0.3, 0.22)
const WINDOW_COLOR := Color(0.2, 0.3, 0.4)
const SHOP_GLASS := Color(0.5, 0.7, 0.8)
const TRUNK_COLOR := Color(0.42, 0.3, 0.2)
const CROWN_COLOR := Color(0.25, 0.55, 0.25)
const PALM_LEAF := Color(0.2, 0.62, 0.25)
const POLE_COLOR := Color(0.3, 0.3, 0.32)
const LAMP_COLOR := Color(1.0, 0.95, 0.7)
const SIDEWALK_EDGE_X := 6.5
const TREE_SPACING := 14.0
const MODEL_DIR := "res://models/buildings/"
const COMMERCIAL_SCALE := 8.0
const SUBURBAN_SCALE := 6.0
const IMPORTANT_MODELS := [
	"building-a", "building-b", "building-c", "building-d", "building-e", "building-f", "building-g",
	"building-h", "building-i", "building-j", "building-k", "building-l", "building-m", "building-n",
	"building-skyscraper-a", "building-skyscraper-b", "building-skyscraper-c", "building-skyscraper-d", "building-skyscraper-e",
]
const VILLAGE_MODELS := [
	"house_type01", "house_type02", "house_type03", "house_type04", "house_type05", "house_type06", "house_type07",
	"house_type08", "house_type09", "house_type10", "house_type11", "house_type12", "house_type13", "house_type14",
	"house_type15", "house_type16", "house_type17", "house_type18", "house_type19", "house_type20", "house_type21",
]


func build_city(city_name: String, z: float, important: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(city_name)
	var blocks := 6 if important else 3
	for side in [-1.0, 1.0]:
		for _block in range(blocks):
			_build_building(rng, side, z, important)
		for index in range(-3, 4):
			var tree_z := z + index * TREE_SPACING
			if index % 2 == 0:
				_build_palm(rng, side * SIDEWALK_EDGE_X, tree_z)
			else:
				_build_round_tree(rng, side * SIDEWALK_EDGE_X, tree_z)
			_build_lamp(side * (SIDEWALK_EDGE_X + 0.8), tree_z + TREE_SPACING * 0.5)
		_build_market_stall(rng, side, z + 18.0)
	if important:
		_build_checkpoint(z)
	_build_bus_shelter(z + 8.0)


func build_station_sign(z: float, text: String) -> Label3D:
	var pole_x := -SIDEWALK_EDGE_X - 1.6
	_box(Vector3(0.14, 5.0, 0.14), Vector3(pole_x, 2.5, z), POLE_COLOR)
	_box(Vector3(4.6, 1.2, 0.12), Vector3(pole_x, 5.2, z), Color(0.1, 0.3, 0.55))
	var label := Label3D.new()
	label.text = text
	label.font_size = 28
	label.pixel_size = 0.006
	label.outline_size = 6
	label.modulate = Color.WHITE
	label.position = Vector3(pole_x, 5.2, z + 0.1)
	add_child(label)
	return label


func _build_building(rng: RandomNumberGenerator, side: float, z: float, important: bool) -> void:
	if _place_model(rng, side, z, important):
		return
	var width := rng.randf_range(7.0, 11.0)
	var depth := rng.randf_range(9.0, 15.0)
	var floors := rng.randi_range(4, 7) if important else rng.randi_range(2, 3)
	var height := floors * 3.2
	var x := side * rng.randf_range(13.0, 19.0)
	var building_z := z + rng.randf_range(-42.0, 42.0)
	var facade: Color = FACADE_COLORS[rng.randi() % FACADE_COLORS.size()]
	var face_x := x - side * (width * 0.5 + 0.03)
	_box(Vector3(width, height, depth), Vector3(x, height * 0.5, building_z), facade)

	if rng.randf() < 0.5:
		_box(Vector3(width + 0.2, 0.5, depth + 0.2), Vector3(x, height + 0.25, building_z), facade.darkened(0.15))
	else:
		for roof_side in [-1.0, 1.0]:
			var roof := _box(Vector3(width * 0.62, 0.22, depth + 0.4), Vector3(x + roof_side * width * 0.2, height + 0.95, building_z), ROOF_COLOR)
			roof.rotation_degrees = Vector3(0.0, 0.0, -roof_side * 26.0)

	var window_count := maxi(int(depth / 2.4), 2)
	for floor_index in range(1, floors):
		for window_index in range(window_count):
			var window_z := building_z - depth * 0.5 + 1.2 + window_index * (depth - 2.4) / float(window_count - 1)
			_box(Vector3(0.06, 1.4, 1.1), Vector3(face_x, floor_index * 3.2 + 1.6, window_z), WINDOW_COLOR)
	if rng.randf() < 0.55:
		var awning: Color = AWNING_COLORS[rng.randi() % AWNING_COLORS.size()]
		_box(Vector3(0.9, 0.12, depth * 0.9), Vector3(face_x - side * 0.4, 2.9, building_z), awning)
		_box(Vector3(0.05, 1.8, depth * 0.85), Vector3(face_x, 1.3, building_z), SHOP_GLASS)
	else:
		_box(Vector3(0.05, 1.8, depth * 0.5), Vector3(face_x, 1.3, building_z), WINDOW_COLOR)


func _place_model(rng: RandomNumberGenerator, side: float, z: float, important: bool) -> bool:
	var names: Array = IMPORTANT_MODELS if important else VILLAGE_MODELS
	var model_scale := COMMERCIAL_SCALE if important else SUBURBAN_SCALE
	var model_name: String = names[rng.randi() % names.size()]
	var path := "%s%s.glb" % [MODEL_DIR, model_name]
	if not ResourceLoader.exists(path):
		return false
	var packed := load(path) as PackedScene
	if packed == null:
		return false
	var node := packed.instantiate() as Node3D
	var bounds := VehicleBuilder._local_bounds(node)
	var centre := bounds.get_center()
	var x := side * rng.randf_range(13.0, 19.0)
	var building_z := z + rng.randf_range(-42.0, 42.0)
	node.scale = Vector3(model_scale, model_scale, model_scale)
	node.position = Vector3(x - centre.x * model_scale, -bounds.position.y * model_scale, building_z - centre.z * model_scale)
	node.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
	add_child(node)
	return true


func _build_palm(rng: RandomNumberGenerator, x: float, z: float) -> void:
	var height := rng.randf_range(6.0, 8.5)
	_box_cylinder(Vector3(x, height * 0.5, z), 0.22, 0.32, height, TRUNK_COLOR)
	for leaf_index in range(7):
		var leaf := _box(Vector3(3.6, 0.1, 0.8), Vector3(x, height + 0.1, z), PALM_LEAF)
		leaf.rotation_degrees = Vector3(rng.randf_range(-18.0, 4.0), leaf_index * (360.0 / 7.0), rng.randf_range(-22.0, 22.0))
		leaf.translate_object_local(Vector3(0.0, 0.0, 1.5))


func _build_round_tree(rng: RandomNumberGenerator, x: float, z: float) -> void:
	var trunk_height := rng.randf_range(2.4, 3.0)
	_box_cylinder(Vector3(x, trunk_height * 0.5, z), 0.2, 0.28, trunk_height, TRUNK_COLOR)
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	var radius := rng.randf_range(1.8, 2.4)
	sphere.radius = radius
	sphere.height = radius * 1.8
	crown.mesh = sphere
	crown.material_override = _material(CROWN_COLOR.darkened(rng.randf_range(0.0, 0.2)))
	crown.position = Vector3(x, trunk_height + radius * 0.8, z)
	add_child(crown)


func _build_lamp(x: float, z: float) -> void:
	_box_cylinder(Vector3(x, 2.6, z), 0.08, 0.1, 5.2, POLE_COLOR)
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.3
	sphere.height = 0.6
	bulb.mesh = sphere
	bulb.material_override = _material(LAMP_COLOR)
	bulb.position = Vector3(x, 5.3, z)
	add_child(bulb)


func _build_market_stall(rng: RandomNumberGenerator, side: float, z: float) -> void:
	var x := side * (SIDEWALK_EDGE_X + 1.8)
	_box(Vector3(2.2, 0.15, 1.6), Vector3(x, 1.0, z), Color(0.5, 0.36, 0.22))
	for post_z in [-0.7, 0.7]:
		_box(Vector3(0.08, 2.0, 0.08), Vector3(x, 1.0, z + post_z), POLE_COLOR)
	var awning: Color = AWNING_COLORS[rng.randi() % AWNING_COLORS.size()]
	_box(Vector3(2.4, 0.1, 1.9), Vector3(x, 2.1, z), awning)
	_box(Vector3(0.9, 0.5, 0.6), Vector3(x, 1.3, z), Color(0.95, 0.6, 0.2))


func _build_checkpoint(z: float) -> void:
	for side in [-1.0, 1.0]:
		_box(Vector3(0.15, 4.0, 0.15), Vector3(side * 8.0, 2.0, z), POLE_COLOR)
		var flag := _box(Vector3(0.1, 1.6, 1.6), Vector3(side * 8.0, 3.6, z), Color.WHITE)
		flag.material_override = _checker_material()


func _build_bus_shelter(z: float) -> void:
	_box(Vector3(3.2, 0.2, 2.2), Vector3(SIDEWALK_EDGE_X + 1.0, 2.6, z), Color(0.1, 0.5, 0.45))
	for post_z in [-0.9, 0.9]:
		_box(Vector3(0.12, 2.6, 0.12), Vector3(SIDEWALK_EDGE_X + 1.0, 1.3, z + post_z), POLE_COLOR)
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


func _box_cylinder(pos: Vector3, top_radius: float, bottom_radius: float, height: float, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top_radius
	cylinder.bottom_radius = bottom_radius
	cylinder.height = height
	mesh_instance.mesh = cylinder
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	add_child(mesh_instance)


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
