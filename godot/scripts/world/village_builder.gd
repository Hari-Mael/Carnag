class_name VillageBuilder
extends Node3D

const STYLES_PATH := "res://data/village_styles.json"
const WOOD := Color("5b3d27")
const DARK := Color("2a1d16")

static var _styles := {}


static func style_for(region_name: String) -> Dictionary:
	if _styles.is_empty():
		_styles = JSON.parse_string(FileAccess.get_file_as_string(STYLES_PATH))
	var region_id := String(Regions.by_name(region_name).get("id", "analamanga"))
	return _styles.get(region_id, _styles["analamanga"])


func build(region_name: String, z: float, seed_text: String, houses_per_side: int) -> void:
	var style := style_for(region_name)
	var features: Array = style["features"]
	var trees: Array = style["trees"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_text)
	var spacing := 9.5
	for side in [-1.0, 1.0]:
		var soil := WorldKit.textured("soil", Color(String(style["ground"])).darkened(0.22), 5.0)
		WorldKit.box(self, Vector3(26.0, 0.04, houses_per_side * spacing + 8.0), Vector3(side * 20.4, 0.02, z), soil)
		for index in range(houses_per_side):
			var at := Vector3(side * rng.randf_range(12.0, 15.0), 0.0, z + (index - (houses_per_side - 1) * 0.5) * spacing + rng.randf_range(-1.2, 1.2))
			_house(style, at, side, rng)
			WorldKit.tree(self, String(trees[rng.randi() % trees.size()]), Vector3(side * rng.randf_range(19.0, 27.0), 0.0, at.z + 4.0), rng)
		if features.has("palisade"):
			_palisade(side, z, houses_per_side * spacing)
		if features.has("tamboho"):
			_wall(side, z, houses_per_side * spacing)
		if features.has("cactus"):
			_cactus_fence(side, z, houses_per_side * spacing, rng)
	for index in range(houses_per_side * 6):
		var edge := -1.0 if index % 2 == 0 else 1.0
		WorldKit.tuft(self, Vector3(edge * rng.randf_range(8.0, 11.0), 0.0, z + rng.randf_range(-0.5, 0.5) * houses_per_side * spacing), rng)
	if features.has("zebu"):
		for index in range(3):
			_zebu(Vector3(rng.randf_range(9.0, 10.5), 0.0, z + 7.0 + index * 2.8), rng)
	if features.has("tomb"):
		_tomb(Vector3(-24.0, 0.0, z + 6.0))
	if features.has("pirogue"):
		_pirogue(Vector3(9.4, 0.3, z - 8.0))


func _house(style: Dictionary, at: Vector3, side: float, rng: RandomNumberGenerator) -> void:
	var features: Array = style["features"]
	var house := Node3D.new()
	house.position = at
	house.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
	add_child(house)
	var wall := WorldKit.textured(String(style["walls"]), Color(String(style["wall_color"])).darkened(rng.randf_range(-0.08, 0.1)), 2.2)
	var roof := WorldKit.textured(String(style["roof"]), Color(String(style["roof_color"])), 2.0)
	var floors := int(style["floors"])
	var width := rng.randf_range(4.2, 5.4)
	var depth := rng.randf_range(3.4, 4.2)
	var height := 2.6 * floors
	var base := 0.0
	if features.has("stilts"):
		base = 0.9
		for x in [-1.0, 0.0, 1.0]:
			for side_z in [-1.0, 1.0]:
				WorldKit.cylinder(house, 0.12, 0.12, base, Vector3(x * (width * 0.5 - 0.15), base * 0.5, side_z * (depth * 0.5 - 0.15)), WorldKit.flat(WOOD))
		for step in range(3):
			WorldKit.box(house, Vector3(1.1, 0.12, 0.35), Vector3(0, base - 0.25 - step * 0.28, depth * 0.5 + 0.2 + step * 0.35), WorldKit.flat(WOOD))
	WorldKit.box(house, Vector3(width, height, depth), Vector3(0, base + height * 0.5, 0), wall)
	var rise := depth * (0.62 if style["roof"] == "thatch" else 0.5)
	var gable_roof := Node3D.new()
	gable_roof.position = Vector3(0, base + height + rise * 0.5, 0)
	gable_roof.rotation_degrees.y = 90.0
	house.add_child(gable_roof)
	WorldKit.gable(gable_roof, Vector3(depth + 0.9, rise, width + 0.6), Vector3.ZERO, roof)
	WorldKit.box(house, Vector3(0.95, 1.8, 0.08), Vector3(0, base + 0.9, depth * 0.5 + 0.02), WorldKit.flat(DARK))
	for floor_index in range(floors):
		for x in [-1.0, 1.0]:
			var window_at := Vector3(x * width * 0.3, base + floor_index * 2.6 + 1.55, depth * 0.5 + 0.02)
			WorldKit.box(house, Vector3(0.95, 1.05, 0.05), window_at, WorldKit.flat(Color("d8cfc0")))
			WorldKit.box(house, Vector3(0.75, 0.85, 0.08), window_at, WorldKit.flat(DARK))
	if features.has("veranda"):
		var post := WorldKit.flat(Color("e4d9c4") if style["walls"] == "brick" else WOOD)
		WorldKit.box(house, Vector3(width + 0.4, 0.12, 1.1), Vector3(0, base + 2.6, depth * 0.5 + 0.55), WorldKit.flat(WOOD))
		for index in range(4):
			var x := -width * 0.5 + index * width / 3.0
			WorldKit.cylinder(house, 0.1, 0.1, 5.1, Vector3(x, base + 2.55, depth * 0.5 + 1.0), post)
		WorldKit.box(house, Vector3(width + 0.3, 0.1, 0.08), Vector3(0, base + 3.4, depth * 0.5 + 1.05), post)
		WorldKit.box(house, Vector3(width + 0.8, 0.14, 1.4), Vector3(0, base + height - 0.1, depth * 0.5 + 0.6), roof, Vector3(12, 0, 0))


func _palisade(side: float, z: float, length: float) -> void:
	var wood := WorldKit.textured("planks", Color("80603f"), 1.0)
	for index in range(int(length / 0.8)):
		var at_z := z - length * 0.5 + index * 0.8
		if index % 9 > 1:
			WorldKit.cylinder(self, 0.08, 0.02, 1.2 + 0.15 * (index % 3), Vector3(side * 9.0, 0.6, at_z), wood)


func _wall(side: float, z: float, length: float) -> void:
	var earth := WorldKit.textured("soil", Color("9c4f30"), 2.0)
	for index in range(int(length / 9.5)):
		WorldKit.box(self, Vector3(0.45, 1.0, 6.0), Vector3(side * 9.2, 0.5, z - length * 0.5 + index * 9.5 + 3.0), earth)


func _cactus_fence(side: float, z: float, length: float, rng: RandomNumberGenerator) -> void:
	var green := WorldKit.flat(Color("4f7a3a"))
	for index in range(int(length / 1.1)):
		var at := Vector3(side * 9.0, 0.45, z - length * 0.5 + index * 1.1)
		WorldKit.sphere(self, 0.45, 0.9, at, green)
		WorldKit.sphere(self, 0.3, 0.75, at + Vector3(rng.randf_range(-0.2, 0.2), 0.6, 0.15), green)


func _zebu(at: Vector3, rng: RandomNumberGenerator) -> void:
	var hide := WorldKit.flat([Color("6e4a33"), Color("2f2723"), Color("c9b8a0")][rng.randi() % 3])
	WorldKit.sphere(self, 0.55, 0.9, at + Vector3(0, 0.95, 0), hide).scale = Vector3(1.0, 1.0, 1.6)
	WorldKit.sphere(self, 0.3, 0.55, at + Vector3(0, 1.45, -0.35), hide)
	WorldKit.sphere(self, 0.26, 0.5, at + Vector3(0, 1.25, -1.05), hide)
	for x in [-1.0, 1.0]:
		for side_z in [-0.5, 0.5]:
			WorldKit.cylinder(self, 0.09, 0.11, 0.7, at + Vector3(x * 0.28, 0.35, side_z), hide)
		WorldKit.cylinder(self, 0.06, 0.01, 0.55, at + Vector3(x * 0.3, 1.6, -1.05), WorldKit.flat(Color("e8e0cc")), Vector3(0, 0, -x * 35.0))


func _tomb(at: Vector3) -> void:
	var stone := WorldKit.textured("brick", Color("9b958a"), 1.6)
	WorldKit.box(self, Vector3(6.0, 1.1, 6.0), at + Vector3(0, 0.55, 0), stone)
	for x in [-2.0, 0.0, 2.0]:
		WorldKit.cylinder(self, 0.14, 0.14, 1.8, at + Vector3(x, 2.0, 2.2), WorldKit.flat(WOOD))
		for level in range(3):
			WorldKit.box(self, Vector3(0.5 - level * 0.1, 0.16, 0.16), at + Vector3(x, 2.1 + level * 0.35, 2.2), WorldKit.flat(WOOD))
		WorldKit.sphere(self, 0.22, 0.3, at + Vector3(x, 3.0, 2.2), WorldKit.flat(Color("e8e0cc")))


func _pirogue(at: Vector3) -> void:
	var wood := WorldKit.textured("planks", Color("6e4b30"), 1.0)
	WorldKit.sphere(self, 0.45, 0.6, at, wood).scale = Vector3(1.0, 1.0, 5.0)
