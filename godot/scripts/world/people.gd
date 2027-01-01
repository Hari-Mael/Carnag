class_name People
extends RefCounted

const DIR := "res://models/people/"
const AVATARS := [
	"female_adult_02", "male_adult_02", "female_adult_03", "male_adult_04", "female_adult_08", "male_adult_06",
	"female_adult_09", "male_adult_10", "female_adult_11", "male_adult_12", "female_adult_12", "male_adult_18",
]
const VIEW := 95.0
const STEP_SECONDS := 0.35

static var _meshes := {}
static var _materials := {}


static func spawn(parent: Node3D, avatar: int, pose: String) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh(avatar, pose)
	instance.visibility_range_end = VIEW
	instance.set_meta("avatar", avatar)
	parent.add_child(instance)
	return instance


static func mesh(avatar: int, pose: String) -> Mesh:
	var id: String = AVATARS[posmod(avatar, AVATARS.size())]
	var key := "%s_%s" % [id, pose]
	if not _meshes.has(key):
		var loaded: ArrayMesh = load("%s%s.res" % [DIR, key])
		for surface in loaded.get_surface_count():
			loaded.surface_set_material(surface, _material(id, loaded.surface_get_name(surface)))
		_meshes[key] = loaded
	return _meshes[key]


static func walk(body: MeshInstance3D, seconds: float) -> void:
	var avatar: int = body.get_meta("avatar")
	var frame := int(seconds / STEP_SECONDS + avatar) % 4
	body.mesh = mesh(avatar, ["walk_a", "stand", "walk_b", "stand"][frame])


static func rest(body: MeshInstance3D, pose: String) -> void:
	body.mesh = mesh(body.get_meta("avatar"), pose)


static func _material(id: String, part: String) -> StandardMaterial3D:
	var key := "%s_%s" % [id, part]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.roughness = 0.9
		var path := "%s%s.%s" % [DIR, key, "png" if part == "opacity" else "jpg"]
		if ResourceLoader.exists(path):
			material.albedo_texture = load(path)
		else:
			material.albedo_color = Color(0.08, 0.06, 0.05)
		if part == "opacity":
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			material.alpha_scissor_threshold = 0.4
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = material
	return _materials[key]
