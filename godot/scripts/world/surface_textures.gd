class_name SurfaceTextures
extends RefCounted

const SIZE := 256
const ASPHALT_LIGHT := Color(0.34, 0.34, 0.37)
const ASPHALT_DARK := Color(0.16, 0.16, 0.18)
const CONCRETE_LIGHT := Color(0.9, 0.88, 0.82)
const CONCRETE_DARK := Color(0.66, 0.64, 0.59)
const GRASS_LIGHT := Color(0.5, 0.8, 0.38)
const GRASS_DARK := Color(0.26, 0.52, 0.22)

static var _cache: Dictionary = {}


static func asphalt() -> StandardMaterial3D:
	return _material("asphalt", ASPHALT_LIGHT, ASPHALT_DARK, 1, 0.92)


static func concrete() -> StandardMaterial3D:
	return _material("concrete", CONCRETE_LIGHT, CONCRETE_DARK, 2, 0.8)


static func grass() -> StandardMaterial3D:
	return _material("grass", GRASS_LIGHT, GRASS_DARK, 3, 0.95)


static func _material(key: String, light: Color, dark: Color, seed_value: int, roughness: float) -> StandardMaterial3D:
	if not _cache.has(key):
		_cache[key] = _build_texture(light, dark, seed_value)
	var material := StandardMaterial3D.new()
	material.albedo_texture = _cache[key]
	material.albedo_color = Color.WHITE
	material.roughness = roughness
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return material


static func _build_texture(light: Color, dark: Color, seed_value: int) -> ImageTexture:
	var broad := FastNoiseLite.new()
	broad.noise_type = FastNoiseLite.TYPE_SIMPLEX
	broad.frequency = 0.03
	broad.seed = seed_value
	var grain := FastNoiseLite.new()
	grain.noise_type = FastNoiseLite.TYPE_SIMPLEX
	grain.frequency = 0.45
	grain.seed = seed_value + 100
	var image := Image.create(SIZE, SIZE, true, Image.FORMAT_RGB8)
	for x in range(SIZE):
		for y in range(SIZE):
			var mix := clampf(broad.get_noise_2d(x, y) * 0.5 + 0.5, 0.0, 1.0)
			mix = clampf(mix + grain.get_noise_2d(x, y) * 0.12, 0.0, 1.0)
			image.set_pixel(x, y, light.lerp(dark, mix))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
