class_name WorldKit
extends RefCounted

const TEXTURE_SIZE := 64
const VIEW_DISTANCE := 260.0

const PHOTOS := {
	"brick": "Bricks001", "planks": "planks", "thatch": "thatch", "tile": "tiles", "shingle": "planks",
	"soil": "soil", "sand": "sand", "paving": "paving", "asphalt": "asphalt", "grass": "grass",
	"glass": "Facade006", "tower": "Facade018A", "office": "Facade001",
}

static var _materials := {}
static var _scenes := {}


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
		if PHOTOS.has(pattern):
			var photo: Texture2D = load("res://textures/%s.jpg" % PHOTOS[pattern])
			material.albedo_texture = photo
			material.albedo_color = _tint(photo, color)
		else:
			material.albedo_texture = ImageTexture.create_from_image(_image(pattern, color))
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE / metres
		material.roughness = 0.25 if pattern == "glass" else 0.9
		material.metallic = 0.35 if pattern == "glass" else 0.0
		_materials[key] = material
	return _materials[key]


static func _tint(photo: Texture2D, target: Color) -> Color:
	if target == Color.WHITE:
		return Color.WHITE
	var sample := photo.get_image()
	if sample.is_compressed():
		sample.decompress()
	sample.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	var average := sample.get_pixel(0, 0)
	return Color(
		minf(target.r / maxf(average.r, 0.05), 1.5),
		minf(target.g / maxf(average.g, 0.05), 1.5),
		minf(target.b / maxf(average.b, 0.05), 1.5))


static func model(parent: Node3D, asset: String, at: Vector3, target_height: float, yaw: float = 0.0, view_distance: float = 170.0) -> Node3D:
	var path := "res://models/scenery/%s.glb" % asset
	if not _scenes.has(asset):
		var scene: PackedScene = load(path)
		var probe: Node3D = scene.instantiate()
		_scenes[asset] = {"scene": scene, "bounds": VehicleBuilder._local_bounds(probe)}
		probe.free()
	var bounds: AABB = _scenes[asset]["bounds"]
	var holder := Node3D.new()
	var instance: Node3D = _scenes[asset]["scene"].instantiate()
	var factor := target_height / maxf(bounds.size.y, 0.01)
	var centre := bounds.get_center()
	instance.scale = Vector3.ONE * factor
	instance.position = Vector3(-centre.x, -bounds.position.y, -centre.z) * factor
	holder.position = at
	holder.rotation_degrees.y = yaw
	holder.add_child(instance)
	parent.add_child(holder)
	for mesh in holder.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).visibility_range_end = view_distance
	return holder


static func model_size(asset: String) -> Vector3:
	return (_scenes[asset]["bounds"] as AABB).size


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
	var leaf := flat(Color("3f8a35"))
	var yaw := rng.randf_range(0.0, 360.0)
	var height := rng.randf_range(5.5, 7.5)
	match kind:
		"cypress":
			model(parent, "pine_tree", at, height, yaw)
		"palm":
			model(parent, "coconut_palm_tree" if rng.randf() < 0.65 else "date_palm_tree", at, height + 1.0, yaw)
		"ravinala":
			cylinder(parent, 0.28, 0.22, height * 0.6, at + Vector3(0, height * 0.3, 0), textured("planks", Color("7a5c40"), 1.0))
			for index in range(-5, 6):
				var tilt := index * 15.0
				var direction := Vector3(0, 1, 0).rotated(Vector3.FORWARD, deg_to_rad(tilt))
				box(parent, Vector3(0.09, 2.2, 0.09), at + Vector3(0, height * 0.6, 0) + direction * 1.1, leaf, Vector3(0, 0, tilt))
				sphere(parent, 0.34, 1.8, at + Vector3(0, height * 0.6, 0) + direction * 2.7, leaf).rotation_degrees.z = tilt
		"baobab":
			var bark := textured("soil", Color("a58d78"), 2.0)
			cylinder(parent, 1.3, 0.85, height, at + Vector3(0, height * 0.5, 0), bark)
			for index in range(5):
				var angle := index * TAU / 5.0
				var direction := Vector3(0.7, 0.7, 0).rotated(Vector3.UP, angle)
				cylinder(parent, 0.2, 0.1, 1.8, at + Vector3(0, height + 0.5, 0) + direction * 0.7, bark, Vector3(0, rad_to_deg(angle), -45))
			model(parent, "tree_small_02", at + Vector3(0, height, 0), 3.0, yaw)
		"spiny":
			model(parent, "quiver_tree_01", at, height - 1.5, yaw)
		"eucalyptus":
			model(parent, "tree_small_02", at, height + 2.0, yaw)
		_:
			model(parent, "jacaranda_tree" if rng.randf() < 0.4 else "tree_small_02", at, height, yaw)


static func tuft(parent: Node3D, at: Vector3, rng: RandomNumberGenerator) -> void:
	model(parent, "wild_grass_clump", at, rng.randf_range(0.45, 0.8), rng.randf_range(0.0, 360.0), 70.0)
