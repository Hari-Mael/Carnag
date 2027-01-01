class_name CityBuilder
extends Node3D

var _material_cache: Dictionary = {}

const SHOP_NAMES := ["HOTELY", "ÉPICERIE", "PHARMACIE", "BOULANGERIE", "MOBILE MONEY", "QUINCAILLERIE", "COIFFURE", "BANQUE"]
const POLE_COLOR := Color(0.3, 0.3, 0.32)
const SIDEWALK_EDGE_X := 6.5
const BLOCK_SPACING := 14.0


func build_city(city_name: String, z: float, important: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(city_name)
	var blocks := 4 if important else 3
	for side in [-1.0, 1.0]:
		var paving := WorldKit.textured("paving", Color("807a70"), 3.0)
		WorldKit.box(self, Vector3(34.0, 0.05, blocks * 2 * BLOCK_SPACING + 8.0), Vector3(side * 24.4, 0.025, z), paving)
		for index in range(-blocks, blocks):
			var block_z := z + (index + 0.5) * BLOCK_SPACING
			_build_block(rng, side, block_z)
			if important and index % 2 == 0:
				_build_tower(rng, Vector3(side * rng.randf_range(30.0, 46.0), 0.0, block_z), rng.randf_range(34.0, 62.0), 12.0)
			WorldKit.tree(self, "cypress" if index % 2 == 0 else "palm", Vector3(side * 8.2, 0.0, block_z + 6.0), rng)
			_build_lamp(side, block_z - 2.0)
		_build_traffic_light(side, z + 24.0)
		_build_sign(side, z - 18.0, "50" if side > 0.0 else "STOP")
	_build_crosswalk(z + 27.0)
	_build_crosswalk(z - 27.0)
	_build_billboard(z - 8.0, city_name)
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


func _build_block(rng: RandomNumberGenerator, side: float, z: float) -> void:
	var pick := rng.randf()
	if pick < 0.5:
		var asset: String = ["brick_apartment_building", "brick_apartment_building", "hospital_building", "supermarket_building"][rng.randi() % 4]
		var height := {"brick_apartment_building": 17.0, "hospital_building": 15.0, "supermarket_building": 6.0}[asset] as float
		var building := WorldKit.model(self, asset, Vector3.ZERO, height, -90.0 * side, 260.0)
		var size := WorldKit.model_size(asset)
		var factor := height / size.y
		var fit := minf(1.0, 13.0 / (size.x * factor))
		building.scale = Vector3.ONE * fit
		building.position = Vector3(side * (11.0 + size.z * factor * fit * 0.5), 0.0, z)
		return
	var width := rng.randf_range(7.0, 9.0)
	var depth := rng.randf_range(10.5, 12.5)
	var x := side * (11.0 + width * 0.5)
	var face_x := side * 10.9
	var height := rng.randi_range(4, 8) * 3.2
	var skin: String = ["office", "glass", "tower"][rng.randi() % 3]
	WorldKit.box(self, Vector3(width, height, depth), Vector3(x, height * 0.5, z), WorldKit.textured(skin, Color.WHITE, 12.8))
	WorldKit.box(self, Vector3(width + 0.4, 0.5, depth + 0.4), Vector3(x, height + 0.25, z), WorldKit.flat(Color("c9c6bf")))
	WorldKit.box(self, Vector3(1.8, 1.2, 2.4), Vector3(x, height + 1.0, z), WorldKit.flat(Color("8d939c")))
	var accent := Color.from_hsv(rng.randf(), 0.65, 0.65)
	WorldKit.box(self, Vector3(0.12, 2.7, depth * 0.86), Vector3(face_x + side * 0.02, 1.35, z), WorldKit.textured("glass", Color.WHITE, 4.0))
	WorldKit.box(self, Vector3(1.3, 0.18, depth * 0.9), Vector3(face_x - side * 0.6, 2.95, z), WorldKit.flat(accent))
	WorldKit.box(self, Vector3(0.14, 0.9, depth * 0.6), Vector3(face_x - side * 0.05, 3.6, z), WorldKit.flat(accent.darkened(0.35)))
	WorldKit.text(self, SHOP_NAMES[rng.randi() % SHOP_NAMES.size()], Vector3(face_x - side * 0.15, 3.6, z), 64, Color.WHITE, -90.0 * side)


func _build_tower(rng: RandomNumberGenerator, base: Vector3, height: float, width: float) -> void:
	var skin := WorldKit.textured("tower" if rng.randf() < 0.5 else "glass", Color.WHITE, 16.0)
	WorldKit.box(self, Vector3(width, height, width), base + Vector3(0, height * 0.5, 0), skin)
	WorldKit.box(self, Vector3(width * 0.7, height * 0.16, width * 0.7), base + Vector3(0, height * 1.08, 0), skin)
	WorldKit.box(self, Vector3(width + 0.3, 0.6, width + 0.3), base + Vector3(0, height, 0), WorldKit.flat(Color("e6e9ee")))


func _build_lamp(side: float, z: float) -> void:
	var metal := WorldKit.flat(Color("59606b"), 0.4)
	WorldKit.cylinder(self, 0.11, 0.07, 6.4, Vector3(side * 7.9, 3.2, z), metal)
	WorldKit.box(self, Vector3(1.9, 0.09, 0.09), Vector3(side * 7.0, 6.4, z), metal)
	WorldKit.box(self, Vector3(0.6, 0.16, 0.3), Vector3(side * 6.1, 6.35, z), WorldKit.flat(Color("fff3c4")))


func _build_traffic_light(side: float, z: float) -> void:
	var metal := WorldKit.flat(POLE_COLOR, 0.4)
	WorldKit.cylinder(self, 0.12, 0.12, 4.6, Vector3(side * 6.2, 2.3, z), metal)
	WorldKit.box(self, Vector3(0.45, 1.3, 0.35), Vector3(side * 6.2, 5.2, z), WorldKit.flat(Color("15171b")))
	var lamps := [Color("5a1414"), Color("5a4a10"), Color("2dff6a")]
	for index in range(3):
		WorldKit.sphere(self, 0.13, 0.26, Vector3(side * 6.2, 5.6 - index * 0.4, z + 0.18), WorldKit.flat(lamps[index], 0.3))


func _build_sign(side: float, z: float, value: String) -> void:
	WorldKit.cylinder(self, 0.06, 0.06, 2.8, Vector3(side * 6.0, 1.4, z), WorldKit.flat(POLE_COLOR))
	WorldKit.cylinder(self, 0.6, 0.6, 0.06, Vector3(side * 6.0, 3.1, z), WorldKit.flat(Color("d51f36")), Vector3(90, 0, 0))
	if value != "STOP":
		WorldKit.cylinder(self, 0.46, 0.46, 0.08, Vector3(side * 6.0, 3.1, z), WorldKit.flat(Color.WHITE), Vector3(90, 0, 0))
	var label := WorldKit.text(self, value, Vector3(side * 6.0, 3.1, z + 0.07), 44 if value != "STOP" else 34, Color.BLACK if value != "STOP" else Color.WHITE)
	label.outline_size = 0


func _build_crosswalk(z: float) -> void:
	for index in range(-4, 5):
		WorldKit.box(self, Vector3(0.6, 0.02, 3.2), Vector3(index * 1.1, 0.075, z), WorldKit.flat(Color("f4f4ef")))


func _build_billboard(z: float, city_name: String) -> void:
	for offset in [-1.6, 1.6]:
		WorldKit.cylinder(self, 0.12, 0.12, 6.0, Vector3(9.6 + offset * 0.2, 3.0, z + offset), WorldKit.flat(POLE_COLOR))
	WorldKit.box(self, Vector3(5.6, 2.2, 0.2), Vector3(9.6, 7.0, z), WorldKit.flat(Color("7b22c9")))
	WorldKit.text(self, "TONGASOA\n%s" % city_name.to_upper(), Vector3(9.6, 7.0, z + 0.12), 56, Color.WHITE)


func _build_checkpoint(z: float) -> void:
	for side in [-1.0, 1.0]:
		_box(Vector3(0.15, 4.0, 0.15), Vector3(side * 8.8, 2.0, z), POLE_COLOR)
		var flag := _box(Vector3(0.1, 1.6, 1.6), Vector3(side * 8.8, 3.6, z), Color.WHITE)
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
	var key := color.to_html()
	if not _material_cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_material_cache[key] = material
	return _material_cache[key]
