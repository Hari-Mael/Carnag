class_name RoadsideKit
extends RefCounted

const VIEW := 120.0
const SKIN := [Color("8a5a3c"), Color("6f4630"), Color("a06c48")]
const CLOTHES := [Color("c8352e"), Color("1f6fb5"), Color("e0a020"), Color("2f8a4c"), Color("7b3f98"), Color("d96a1c"), Color("e8e4d8"), Color("2b2f3a")]

const HEAPS := {
	"fruit": [Color("d9341f"), 0.09], "litchi": [Color("c92c4a"), 0.065], "mango": [Color("e6a11f"), 0.11],
	"potatoes": [Color("b08a52"), 0.09], "peanuts": [Color("c79a5b"), 0.045], "raketa": [Color("b5447a"), 0.085],
	"coconut": [Color("6a8f3a"), 0.17], "rice": [Color("efe8d2"), 0.04],
}


static func person(parent: Node3D, at: Vector3, yaw: float, rng: RandomNumberGenerator, carry: String = "") -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation_degrees.y = yaw
	parent.add_child(root)
	var skin := WorldKit.flat(SKIN[rng.randi() % SKIN.size()])
	var shirt := WorldKit.flat(CLOTHES[rng.randi() % CLOTHES.size()])
	var woman := rng.randf() < 0.5
	var lower := WorldKit.flat(CLOTHES[rng.randi() % CLOTHES.size()].darkened(0.2))
	for x in [-0.11, 0.11]:
		WorldKit.cylinder(root, 0.07, 0.09, 0.8, Vector3(x, 0.4, 0), skin if woman else lower)
	if woman:
		WorldKit.cylinder(root, 0.31, 0.19, 0.62, Vector3(0, 0.77, 0), lower)
	WorldKit.cylinder(root, 0.19, 0.25, 0.65, Vector3(0, 1.17, 0), shirt)
	WorldKit.sphere(root, 0.16, 0.34, Vector3(0, 1.68, 0), skin)
	var raised := carry in ["tray", "sign", "bag"]
	for side in [-1.0, 1.0]:
		var reaching: bool = raised and (side > 0.0 or carry != "bag")
		WorldKit.cylinder(root, 0.05, 0.06, 0.62, Vector3(side * 0.29, 1.28 if reaching else 1.14, 0.22 if reaching else 0.0), shirt, Vector3(-68 if reaching else 0, 0, side * 8.0))
	if rng.randf() < 0.6:
		var straw := WorldKit.flat(Color("d8bd78"))
		WorldKit.cylinder(root, 0.29, 0.29, 0.03, Vector3(0, 1.8, 0), straw)
		WorldKit.cylinder(root, 0.17, 0.13, 0.15, Vector3(0, 1.88, 0), straw)
	if woman:
		WorldKit.box(root, Vector3(0.5, 0.34, 0.06), Vector3(0, 1.32, -0.2), WorldKit.flat(Color("f1ece0")), Vector3(0, 0, 14))
	match carry:
		"tray":
			WorldKit.box(root, Vector3(0.72, 0.05, 0.4), Vector3(0, 1.22, 0.5), WorldKit.flat(Color("9a7046")))
			var food := WorldKit.flat([Color("e2a83c"), Color("c92c4a"), Color("d8c08a")][rng.randi() % 3])
			for index in range(6):
				WorldKit.sphere(root, 0.075, 0.12, Vector3(-0.24 + index % 3 * 0.24, 1.3, 0.41 + index / 3 * 0.17), food)
		"basket":
			WorldKit.cylinder(root, 0.22, 0.34, 0.2, Vector3(0, 2.0, 0), WorldKit.flat(Color("a97c45")))
			for index in range(5):
				WorldKit.sphere(root, 0.09, 0.16, Vector3(cos(index * 1.26) * 0.17, 2.13, sin(index * 1.26) * 0.17), WorldKit.flat(Color("e0a020")))
		"bag":
			WorldKit.box(root, Vector3(0.5, 0.42, 0.28), Vector3(0.44, 1.5, 0.1), WorldKit.flat(Color("35405a")))
		"sack":
			WorldKit.sphere(root, 0.3, 0.72, Vector3(0, 2.05, -0.05), WorldKit.flat(Color("cfc6ae"))).rotation_degrees.z = 90.0
	limit(root)
	return root


static func speech(parent: Node3D, value: String, at: Vector3) -> Label3D:
	var label := WorldKit.text(parent, value, at, 30, Color("fff4c2"))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 10
	label.visibility_range_end = 42.0
	return label


static func stall(parent: Node3D, at: Vector3, yaw: float, goods: String, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation_degrees.y = yaw
	parent.add_child(root)
	var wood := WorldKit.textured("planks", Color("8a6440"), 1.0)
	WorldKit.box(root, Vector3(1.9, 0.08, 0.85), Vector3(0, 0.82, 0), wood)
	for x in [-0.85, 0.85]:
		for z in [-0.34, 0.34]:
			WorldKit.box(root, Vector3(0.08, 0.82, 0.08), Vector3(x, 0.41, z), wood)
	if rng.randf() < 0.5:
		WorldKit.cylinder(root, 0.04, 0.04, 2.5, Vector3(0.7, 1.25, -0.45), wood)
		WorldKit.cylinder(root, 1.25, 0.05, 0.45, Vector3(0.7, 2.6, -0.45), WorldKit.flat(CLOTHES[rng.randi() % CLOTHES.size()]))
	else:
		for x in [-1.05, 1.05]:
			WorldKit.cylinder(root, 0.05, 0.05, 2.3, Vector3(x, 1.15, -0.5), wood)
		WorldKit.box(root, Vector3(2.4, 0.12, 1.5), Vector3(0, 2.35, -0.15), WorldKit.textured("thatch", Color("a8884e"), 1.5), Vector3(10, 0, 0))
	_goods(root, goods, rng)
	limit(root)
	return root


static func _goods(root: Node3D, goods: String, rng: RandomNumberGenerator) -> void:
	if HEAPS.has(goods):
		var colour := WorldKit.flat(HEAPS[goods][0], 0.6)
		var radius: float = HEAPS[goods][1]
		for heap in [-0.55, 0.05, 0.62]:
			for index in range(9):
				var layer := 0 if index < 6 else 1
				var offset := Vector3((index % 3 - 1) * radius * 1.7, 0.88 + radius + layer * radius * 1.5, (index / 3 % 2) * radius * 1.8 - radius)
				WorldKit.sphere(root, radius, radius * 1.8, offset + Vector3(heap, 0, 0), colour)
		return
	for index in range(5):
		var at := Vector3(-0.72 + index * 0.36, 0.86, rng.randf_range(-0.12, 0.12))
		match goods:
			"pots":
				var metal := WorldKit.flat(Color("c3c8cd"), 0.25)
				var size := 0.11 + 0.035 * (index % 3)
				WorldKit.cylinder(root, size * 0.8, size, size * 1.3, at + Vector3(0, size * 0.65, 0), metal)
				WorldKit.sphere(root, 0.035, 0.07, at + Vector3(0, size * 1.38, 0), metal)
			"sculptures", "horn":
				var material := WorldKit.flat(Color("4a2c1a") if goods == "sculptures" else Color("d9c9a3"), 0.4)
				WorldKit.cylinder(root, 0.09, 0.03, 0.42, at + Vector3(0, 0.21, 0), material, Vector3(0, 0, rng.randf_range(-16, 16)))
				WorldKit.sphere(root, 0.07, 0.14, at + Vector3(0, 0.45, 0), material)
			"marquetry", "paper", "silk", "miniatures":
				var tones := {"marquetry": Color("9a6a38"), "paper": Color("ece2c4"), "silk": Color("c9a36a"), "miniatures": Color("2d7fb8")}
				WorldKit.box(root, Vector3(0.28, 0.34, 0.04), at + Vector3(0, 0.18, 0), WorldKit.flat((tones[goods] as Color).darkened(0.12 * (index % 2))), Vector3(-14, 0, 0))
				WorldKit.sphere(root, 0.05, 0.06, at + Vector3(0, 0.2, 0.05), WorldKit.flat(CLOTHES[rng.randi() % CLOTHES.size()]))
			"baskets":
				WorldKit.cylinder(root, 0.1, 0.16, 0.14, at + Vector3(0, 0.07, 0), WorldKit.flat(Color("b88a4e")))
				WorldKit.cylinder(root, 0.13, 0.08, 0.1, at + Vector3(0, 0.2, 0.05), WorldKit.flat(Color("d8bd78")))
			"honey", "foiegras", "drinks", "water", "milk", "baobab":
				var tints := {"honey": Color("c9810f"), "foiegras": Color("d9b98a"), "drinks": Color("b3261e"), "water": Color("a9d4ee"), "milk": Color("f6f4ea"), "baobab": Color("d8c7a0")}
				var glass := WorldKit.flat(tints[goods], 0.2)
				WorldKit.cylinder(root, 0.09, 0.09, 0.26, at + Vector3(0, 0.13, 0), glass)
				WorldKit.cylinder(root, 0.035, 0.035, 0.1, at + Vector3(0, 0.31, 0), WorldKit.flat(Color("2b6f3a")))
			"fritters":
				var gold := WorldKit.flat(Color("c98a2e"))
				for level in range(3):
					WorldKit.sphere(root, 0.12, 0.09, at + Vector3(0, 0.05 + level * 0.07, 0), gold)
			"brochettes":
				WorldKit.box(root, Vector3(0.3, 0.14, 0.34), at + Vector3(0, 0.07, 0), WorldKit.flat(Color("2a2a2c")))
				for stick in range(3):
					WorldKit.box(root, Vector3(0.045, 0.045, 0.4), at + Vector3(-0.09 + stick * 0.09, 0.17, 0), WorldKit.flat(Color("7a3518")))
			"charcoal":
				WorldKit.cylinder(root, 0.17, 0.15, 0.6, Vector3(at.x, 0.3, 0.72), WorldKit.flat(Color("cdc3a8")))
				WorldKit.sphere(root, 0.16, 0.2, Vector3(at.x, 0.64, 0.72), WorldKit.flat(Color("1b1a1a")))
				WorldKit.sphere(root, 0.12, 0.16, at + Vector3(0, 0.08, 0), WorldKit.flat(Color("232121")))
			"fish", "shrimp", "lobster":
				var shade := {"fish": Color("9fb0bd"), "shrimp": Color("e98a6a"), "lobster": Color("b5321f")}
				var body := WorldKit.flat(shade[goods], 0.35)
				for row in range(2):
					WorldKit.sphere(root, 0.07, 0.1, at + Vector3(0, 0.06, -0.14 + row * 0.28), body).scale = Vector3(1.0, 1.0, 2.2)
					WorldKit.box(root, Vector3(0.14, 0.02, 0.07), at + Vector3(0, 0.07, 0.04 + row * 0.28), body)
			"banana":
				var yellow := WorldKit.flat(Color("e9c62c"))
				for finger in range(5):
					WorldKit.cylinder(root, 0.04, 0.02, 0.3, at + Vector3(-0.1 + finger * 0.05, 0.08, 0), yellow, Vector3(70, (finger - 2) * 14, 0))
			"cane":
				for stem in range(3):
					WorldKit.cylinder(root, 0.035, 0.03, 2.0, at + Vector3(stem * 0.08, 0.1, -0.6), WorldKit.flat(Color("8a7f33")), Vector3(-12, 0, 0))
			"vegetables":
				var greens := [Color("3f8a35"), Color("e0701c"), Color("6aa84f"), Color("b03a2e"), Color("e8e4d8")]
				for item in range(4):
					WorldKit.sphere(root, 0.09, 0.16, at + Vector3(item % 2 * 0.14 - 0.07, 0.08, item / 2 * 0.2 - 0.1), WorldKit.flat(greens[index]))
			"cassava":
				for root_index in range(4):
					WorldKit.cylinder(root, 0.055, 0.02, 0.44, at + Vector3(root_index * 0.06 - 0.09, 0.06 + root_index % 2 * 0.06, 0), WorldKit.flat(Color("7c5636")), Vector3(90, root_index * 9, 0))
			"gems":
				WorldKit.box(root, Vector3(0.3, 0.05, 0.4), at + Vector3(0, 0.025, 0), WorldKit.flat(Color("16181d")))
				for stone in range(5):
					WorldKit.sphere(root, 0.032, 0.045, at + Vector3(rng.randf_range(-0.1, 0.1), 0.07, rng.randf_range(-0.14, 0.14)), WorldKit.flat([Color("2b6cff"), Color("ff5aa0"), Color("ffd23f")][stone % 3], 0.1))


static func panel(parent: Node3D, value: String, at: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation_degrees.y = yaw
	parent.add_child(root)
	var wood := WorldKit.flat(Color("5b3d27"))
	for x in [-1.6, 1.6]:
		WorldKit.cylinder(root, 0.08, 0.08, 3.4, Vector3(x, 1.7, 0), wood)
	WorldKit.box(root, Vector3(3.9, 1.35, 0.1), Vector3(0, 3.0, 0), WorldKit.flat(Color("f2e7c9")))
	WorldKit.box(root, Vector3(3.9, 0.14, 0.12), Vector3(0, 3.72, 0), WorldKit.flat(Color("c8352e")))
	var label := WorldKit.text(root, value, Vector3(0, 3.0, 0.07), 40, Color("7a1f12"))
	label.outline_size = 0
	label.visibility_range_end = 90.0
	var lines := value.split("\n")
	var widest := 1
	for line in lines:
		widest = maxi(widest, line.length())
	label.pixel_size = minf(0.01, 3.6 / (widest * 40.0 * 0.62))
	limit(root)
	return root


static func pousse_pousse(parent: Node3D, at: Vector3, yaw: float, rng: RandomNumberGenerator) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation_degrees.y = yaw
	parent.add_child(root)
	var paint := WorldKit.flat(CLOTHES[rng.randi() % CLOTHES.size()], 0.4)
	var black := WorldKit.flat(Color("17181b"))
	WorldKit.box(root, Vector3(1.0, 0.12, 0.8), Vector3(0, 0.72, -0.3), paint)
	WorldKit.box(root, Vector3(1.0, 0.75, 0.1), Vector3(0, 1.14, -0.7), paint)
	WorldKit.box(root, Vector3(1.1, 0.06, 0.8), Vector3(0, 1.95, -0.45), black, Vector3(-12, 0, 0))
	for x in [-0.6, 0.6]:
		WorldKit.cylinder(root, 0.55, 0.55, 0.08, Vector3(x, 0.55, -0.35), black, Vector3(0, 0, 90))
		WorldKit.cylinder(root, 0.16, 0.16, 0.11, Vector3(x, 0.55, -0.35), paint, Vector3(0, 0, 90))
		WorldKit.box(root, Vector3(0.06, 0.06, 1.7), Vector3(x * 0.7, 0.8, 0.75), paint)
		WorldKit.box(root, Vector3(0.05, 1.0, 0.05), Vector3(x * 0.85, 1.45, -0.72), black)
	person(root, Vector3(0, 0, 1.25), 0.0, rng, "sign" if rng.randf() < 0.3 else "")
	limit(root)
	return root


static func limit(root: Node3D) -> void:
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		mesh.visibility_range_end = VIEW
