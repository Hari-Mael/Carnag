class_name SurfaceTextures
extends RefCounted


static func asphalt() -> StandardMaterial3D:
	return WorldKit.textured("asphalt", Color.WHITE, 4.0)


static func concrete() -> StandardMaterial3D:
	return WorldKit.textured("paving", Color("8f8b84"), 2.4)


static func grass() -> StandardMaterial3D:
	return WorldKit.textured("grass", Color.WHITE, 4.0)
