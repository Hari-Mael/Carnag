class_name WorldKit
extends RefCounted

const TEXTURE_SIZE := 64
const VIEW_DISTANCE := 260.0

static var _materials := {}


static func flat(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var key := "flat %s %s" % [color.to_html(), roughness]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		_materials[key] = material
	return _materials[key]


static func textured(pattern: String, color: Color, metres: float) -> StandardMaterial3D:
	var key := "%s %s %s" % [pattern, color.to_html(), metres]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(_image(pattern, color))
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE / metres
		material.roughness = 0.25 if pattern == "glass" else 0.9
		material.metallic = 0.35 if pattern == "glass" else 0.0
		_materials[key] = material
	return _materials[key]


static func _image(pattern: String, color: Color) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(pattern)
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGB8)
	for x in range(TEXTURE_SIZE):
		for y in range(TEXTURE_SIZE):
			image.set_pixel(x, y, _pixel(pattern, color, x, y, rng))
	image.generate_mipmaps()
	return image


static func _pixel(pattern: String, color: Color, x: int, y: int, rng: RandomNumberGenerator) -> Color:
	var noise := rng.randf_range(-0.06, 0.06)
	match pattern:
		"glass":
			if x % 16 < 2 or y % 32 < 6:
				return Color(0.86, 0.88, 0.9)
			return color.lightened(0.22 * float((x + y) % TEXTURE_SIZE) / TEXTURE_SIZE)
		"office":
			if x % 32 > 6 and x % 32 < 27 and y % 32 > 7 and y % 32 < 25:
				return Color(0.2, 0.32, 0.46).lightened(noise + 0.1 * float(y % 32 < 14))
			return color.darkened(absf(noise) * 0.5)
		"brick":
			var offset := 8 if (y / 8) % 2 == 1 else 0
			if y % 8 == 0 or (x + offset) % 16 == 0:
				return color.lightened(0.25)
			return color.darkened(noise + 0.04)
		"planks":
			return color.darkened(0.35) if x % 10 == 0 else color.darkened(noise * 1.5)
		"bamboo":
			return color.darkened(0.3) if x % 6 == 0 or y % 32 == 0 else color.lightened(noise + 0.05 * float(x % 6 == 3))
		"falafa", "reed", "raphia":
			return color.darkened(0.28) if x % 4 == 0 or y % 21 == 0 else color.darkened(noise * 2.0)
		"thatch":
			return color.darkened(0.3 if y % 12 == 0 else noise * 3.0)
		"tile", "shingle":
			if y % 10 == 0 or (x + (y / 10) * 5) % 9 == 0:
				return color.darkened(0.3)
			return color.darkened(noise)
		"paving":
			return color.darkened(0.2) if x % 16 == 0 or y % 16 == 0 else color.darkened(noise * 0.6)
		_:
			return color.darkened(noise)


static func add(parent: Node3D, mesh: Mesh, at: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation_degrees = rotation
	instance.visibility_range_end = VIEW_DISTANCE
	parent.add_child(instance)
	return instance


static func box(parent: Node3D, size: Vector3, at: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(parent, mesh, at, material, rotation)


static func cylinder(parent: Node3D, bottom: float, top: float, height: float, at: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	return add(parent, mesh, at, material, rotation)


static func sphere(parent: Node3D, radius: float, height: float, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 6
	return add(parent, mesh, at, material)


static func gable(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	return add(parent, mesh, at, material)


static func text(parent: Node3D, value: String, at: Vector3, font_size: int, color: Color, yaw: float = 0.0) -> Label3D:
	var label := Label3D.new()
	label.text = value
	label.font = UiKit.font(900)
	label.font_size = font_size
	label.pixel_size = 0.01
	label.modulate = color
	label.outline_size = 8
	label.position = at
	label.rotation_degrees.y = yaw
	label.visibility_range_end = VIEW_DISTANCE * 0.5
	parent.add_child(label)
	return label


static func tree(parent: Node3D, kind: String, at: Vector3, rng: RandomNumberGenerator) -> void:
	var trunk := flat(Color("6b4a31"))
	var leaf := flat(Color("3f8a35").darkened(rng.randf_range(0.0, 0.25)))
	var height := rng.randf_range(5.0, 7.0)
	match kind:
		"cypress":
			cylinder(parent, 0.18, 0.14, 1.2, at + Vector3(0, 0.6, 0), trunk)
			sphere(parent, 0.75, 4.2, at + Vector3(0, 3.0, 0), leaf)
		"palm":
			cylinder(parent, 0.3, 0.16, height, at + Vector3(0, height * 0.5, 0), trunk)
			for index in range(8):
				var yaw := index * 45.0
				box(parent, Vector3(0.5, 0.06, 2.8), at + Vector3(0, height - 0.2, 0) + Vector3(0, 0, 1.3).rotated(Vector3.UP, deg_to_rad(yaw)), leaf, Vector3(16, yaw, 0))
		"ravinala":
			cylinder(parent, 0.28, 0.22, height * 0.6, at + Vector3(0, height * 0.3, 0), trunk)
			for index in range(-5, 6):
				var tilt := index * 15.0
				var direction := Vector3(0, 1, 0).rotated(Vector3.FORWARD, deg_to_rad(tilt))
				box(parent, Vector3(0.09, 2.2, 0.09), at + Vector3(0, height * 0.6, 0) + direction * 1.1, leaf, Vector3(0, 0, tilt))
				sphere(parent, 0.34, 1.8, at + Vector3(0, height * 0.6, 0) + direction * 2.7, leaf).rotation_degrees.z = tilt
		"baobab":
			var bark := flat(Color("a58d78"))
			cylinder(parent, 1.3, 0.85, height, at + Vector3(0, height * 0.5, 0), bark)
			for index in range(5):
				var direction := Vector3(0.7, 0.7, 0).rotated(Vector3.UP, index * TAU / 5.0)
				sphere(parent, 0.9, 0.9, at + Vector3(0, height, 0) + direction * 1.6, leaf)
				cylinder(parent, 0.2, 0.1, 1.8, at + Vector3(0, height + 0.5, 0) + direction * 0.7, bark, Vector3(0, -rad_to_deg(index * TAU / 5.0), -45))
		"spiny":
			var stem := flat(Color("7f8f5a"))
			for index in range(5):
				var lean := rng.randf_range(-22.0, 22.0)
				var length := rng.randf_range(3.0, 5.5)
				cylinder(parent, 0.11, 0.04, length, at + Vector3(index * 0.18 - 0.4, length * 0.45, rng.randf_range(-0.4, 0.4)), stem, Vector3(0, 0, lean))
		"eucalyptus":
			cylinder(parent, 0.22, 0.12, height, at + Vector3(0, height * 0.5, 0), flat(Color("b5a48c")))
			sphere(parent, 1.1, 3.6, at + Vector3(0, height, 0), flat(Color("5d8a62")))
		_:
			cylinder(parent, 0.25, 0.2, 2.6, at + Vector3(0, 1.3, 0), trunk)
			sphere(parent, 1.7, 2.9, at + Vector3(0, 3.6, 0), leaf)
