class_name VehicleBuilder
extends RefCounted

const SECTIONS := 30
const POINTS := 28
const SUPERELLIPSE := 0.4
const GLASS := Color(0.09, 0.14, 0.2)
const SKIRT := Color(0.1, 0.1, 0.12)
const CHROME := Color(0.8, 0.82, 0.85)
const TIRE := Color(0.06, 0.06, 0.07)
const RIM := Color(0.7, 0.72, 0.76)
const HEADLIGHT := Color(1.0, 0.97, 0.78)
const TAIL_LIGHT := Color(0.85, 0.08, 0.08)
const WHITE_TRIM := Color(0.96, 0.96, 0.96)

const SPECS := {
	"tuk-tuk": {
		"style": "tricycle", "length": 2.8, "height": 1.7, "width": 1.35, "slope": 0.0, "axles": 1,
		"base": Color(0.98, 0.8, 0.12), "accent": Color(0.1, 0.1, 0.11),
		"window_top": 1.2, "window_bottom": 0.85,
	},
	"bajaj": {
		"style": "tricycle", "length": 2.9, "height": 1.7, "width": 1.35, "slope": 0.0, "axles": 1,
		"base": Color(0.16, 0.6, 0.34), "accent": Color(0.96, 0.96, 0.94),
		"window_top": 1.2, "window_bottom": 0.85,
	},
	"chevrolet-camaro-noire": {
		"length": 4.8, "height": 1.35, "width": 1.9, "slope": 0.3, "axles": 1,
		"base": Color(0.03, 0.03, 0.035), "accent": Color(0.08, 0.08, 0.09),
		"window_top": 1.08, "window_bottom": 0.72, "spoiler": true,
	},
	"chevrolet-camaro-turquoise": {
		"length": 4.85, "height": 1.34, "width": 2.04, "slope": 0.3, "axles": 1,
		"base": Color(0.04, 0.56, 0.59), "accent": Color(0.08, 0.08, 0.09),
		"window_top": 1.08, "window_bottom": 0.72, "spoiler": true,
	},
	"chevrolet-camaro-grise": {
		"length": 4.9, "height": 1.36, "width": 1.94, "slope": 0.3, "axles": 1,
		"base": Color(0.47, 0.49, 0.51), "accent": Color(0.08, 0.08, 0.09),
		"window_top": 1.08, "window_bottom": 0.72, "spoiler": true,
	},
	"chevrolet-camaro-blanche": {
		"length": 4.8, "height": 1.35, "width": 1.9, "slope": 0.3, "axles": 1,
		"base": Color(0.91, 0.92, 0.93), "accent": Color(0.08, 0.08, 0.09),
		"window_top": 1.08, "window_bottom": 0.72, "spoiler": true,
	},
	"chevrolet-camaro-bleue": {
		"length": 4.9, "height": 1.35, "width": 1.92, "slope": 0.3, "axles": 1,
		"base": Color(0.04, 0.5, 0.84), "accent": Color(0.08, 0.08, 0.09),
		"window_top": 1.08, "window_bottom": 0.72, "spoiler": true,
	},
	"chevrolet-camaro-orange": {
		"length": 5.0, "height": 1.44, "width": 1.92, "slope": 0.3, "axles": 1,
		"base": Color(0.91, 0.32, 0.04), "accent": Color(0.08, 0.08, 0.09),
		"window_top": 1.08, "window_bottom": 0.72, "spoiler": true,
	},
	"chevrolet-camaro-jaune": {
		"length": 4.8, "height": 1.35, "width": 1.9, "slope": 0.3, "axles": 1,
		"base": Color(0.98, 0.78, 0.05), "accent": Color(0.08, 0.08, 0.09),
		"window_top": 1.08, "window_bottom": 0.72, "spoiler": true,
	},
	"mercedes-sprinter": {
		"flip": true,
		"length": 6.0, "height": 2.95, "width": 2.2, "slope": 0.04, "axles": 1,
		"base": Color(0.95, 0.95, 0.96), "accent": Color(0.2, 0.2, 0.22),
		"window_top": 2.45, "window_bottom": 1.25, "roof_rack": true,
	},
	"mazda-tct": {
		"flip": true,
		"length": 7.2, "height": 3.0, "width": 2.4, "slope": 0.22, "axles": 1,
		"base": Color(0.92, 0.45, 0.12), "accent": Color(0.15, 0.15, 0.17),
		"window_top": 2.55, "window_bottom": 1.4,
	},
	"hyundai-county": {
		"flip": true,
		"length": 8.4, "height": 3.3, "width": 2.55, "slope": 0.38, "axles": 2,
		"base": Color(0.42, 0.85, 0.2), "accent": Color(0.05, 0.05, 0.06),
		"window_top": 2.75, "window_bottom": 1.25,
	},
	"mazda-bt50": {
		"flip": true,
		"style": "pickup", "length": 5.3, "height": 2.15, "width": 1.9, "slope": 0.0, "axles": 1,
		"base": Color(0.78, 0.79, 0.83), "accent": Color(0.06, 0.06, 0.07),
		"window_top": 1.8, "window_bottom": 1.2,
	},
	"kia-carnival": {
		"flip": true,
		"length": 5.1, "height": 1.85, "width": 2.0, "slope": 0.28, "axles": 1,
		"base": Color(0.96, 0.96, 0.97), "accent": Color(0.15, 0.15, 0.17),
		"window_top": 1.6, "window_bottom": 0.95, "spoiler": true,
	},
	"renault-master": {
		"flip": true,
		"length": 6.4, "height": 2.85, "width": 2.2, "slope": 0.1, "axles": 1,
		"base": Color(0.75, 0.76, 0.8), "accent": Color(0.8, 0.15, 0.15),
		"window_top": 2.4, "window_bottom": 1.6,
	},
}


static func build(root: Node3D, vehicle_id: String) -> Vector3:
	var spec: Dictionary = SPECS.get(vehicle_id, SPECS["mercedes-sprinter"])
	var length: float = spec["length"]
	var height: float = spec["height"]
	var width: float = spec["width"]
	if _load_model(root, vehicle_id, spec):
		return Vector3(width, height, length)
	if spec.get("style", "") == "tricycle":
		_build_tricycle(root, spec)
		return Vector3(width, height, length)
	if spec.get("style", "") == "pickup":
		_build_pickup(root, spec)
	else:
		_loft_body(root, spec)
		_add_lights_and_trim(root, spec)
	_add_wheels(root, spec)
	if spec.get("roof_rack", false):
		_add_roof_rack(root, spec)
	if spec.get("spoiler", false):
		_add_spoiler(root, spec)
	return Vector3(width, height, length)


static func _load_model(root: Node3D, vehicle_id: String, spec: Dictionary) -> bool:
	var model_path := "res://models/%s.glb" % vehicle_id
	if not ResourceLoader.exists(model_path):
		return false
	var packed := load(model_path) as PackedScene
	if packed == null:
		return false
	var holder := Node3D.new()
	holder.add_child(packed.instantiate())
	root.add_child(holder)
	var bounds := _local_bounds(holder)
	if bounds.size.z <= 0.0:
		holder.queue_free()
		return false
	var target_length: float = spec["length"]
	var factor := target_length / bounds.size.z
	holder.scale = Vector3(factor, factor, factor)
	var centre := bounds.get_center() * factor
	holder.position = Vector3(-centre.x, -bounds.position.y * factor, -centre.z)
	if spec.get("flip", false):
		holder.rotation_degrees.y = 180.0
	return true


static func _local_bounds(holder: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	var stack: Array = [holder]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if node is MeshInstance3D and node.mesh != null:
			var transform := Transform3D.IDENTITY
			var current: Node = node
			while current != holder and current != null:
				if current is Node3D:
					transform = (current as Node3D).transform * transform
				current = current.get_parent()
			var local: AABB = transform * node.mesh.get_aabb()
			if first:
				bounds = local
				first = false
			else:
				bounds = bounds.merge(local)
	return bounds


static func _add_spoiler(root: Node3D, spec: Dictionary) -> void:
	var length: float = spec["length"]
	var height: float = spec["height"]
	var width: float = spec["width"]
	var base: Color = spec["base"]
	_box(root, Vector3(width * 0.8, 0.05, 0.3), Vector3(0.0, height * 0.92, length * 0.5 - 0.25), base)
	_box(root, Vector3(width * 0.5, 0.05, 0.08), Vector3(0.0, height * 0.92 - 0.06, length * 0.5 - 0.22), SKIRT)


static func _add_roof_rack(root: Node3D, spec: Dictionary) -> void:
	var length: float = spec["length"]
	var height: float = spec["height"]
	var width: float = spec["width"]
	var rack_y := height * 0.98 + 0.12
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.05, 0.06, length * 0.85), Vector3(side * width * 0.36, rack_y, 0.0), CHROME)
	for z in [-length * 0.3, 0.0, length * 0.3]:
		_box(root, Vector3(width * 0.7, 0.05, 0.05), Vector3(0.0, rack_y, z), CHROME)
	_box(root, Vector3(width * 0.6, 0.05, 0.05), Vector3(0.0, rack_y + 0.08, -length * 0.42), CHROME)


static func _build_pickup(root: Node3D, spec: Dictionary) -> void:
	var length: float = spec["length"]
	var width: float = spec["width"]
	var base: Color = spec["base"]
	var dark: Color = spec["accent"]
	var front := -length * 0.5
	var back := length * 0.5
	var cab_front := front + 0.5
	var cab_back := -0.35
	var cab_mid := (cab_front + cab_back) * 0.5
	var cab_len := cab_back - cab_front
	var bed_front := cab_back
	var bed_mid := (bed_front + back) * 0.5
	var bed_len := back - bed_front

	_box(root, Vector3(width - 0.1, 0.35, length), Vector3(0.0, 0.55, 0.0), dark)
	_box(root, Vector3(width - 0.2, 0.22, cab_front - front + 0.2), Vector3(0.0, 0.95, (front + cab_front) * 0.5), base)
	_box(root, Vector3(width, 0.95, cab_len), Vector3(0.0, 1.38, cab_mid), base)
	_box(root, Vector3(width - 0.15, 0.08, cab_len - 0.2), Vector3(0.0, 1.87, cab_mid), base)
	var windshield := _box(root, Vector3(width - 0.2, 0.75, 0.06), Vector3(0.0, 1.5, cab_front + 0.05), GLASS)
	windshield.rotation_degrees = Vector3(-30.0, 0.0, 0.0)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.05, 0.6, cab_len - 0.5), Vector3(side * (width * 0.5 + 0.01), 1.55, cab_mid), GLASS)
		_box(root, Vector3(0.06, 0.45, 0.6), Vector3(side * (width * 0.5 + 0.02), 1.22, cab_mid + 0.1), dark)
		_box(root, Vector3(0.12, 0.28, 1.1), Vector3(side * (width * 0.5 + 0.02), 0.95, -0.8), dark)
		_box(root, Vector3(0.12, 0.28, 1.1), Vector3(side * (width * 0.5 + 0.02), 0.95, 1.75), dark)
		_box(root, Vector3(0.34, 0.2, 0.06), Vector3(side * width * 0.36, 1.4, front - 0.02), HEADLIGHT)
		_box(root, Vector3(0.3, 0.2, 0.06), Vector3(side * width * 0.36, 1.4, back + 0.02), TAIL_LIGHT)
		_box(root, Vector3(0.1, 0.22, 0.1), Vector3(side * (width * 0.5 + 0.03), 1.3, cab_front + 0.4), CHROME)
	_box(root, Vector3(width - 0.5, 0.5, 0.06), Vector3(0.0, 1.0, front - 0.02), dark)
	_box(root, Vector3(width, 0.32, 0.2), Vector3(0.0, 0.6, front - 0.08), dark)
	_box(root, Vector3(width - 0.1, 0.25, 0.22), Vector3(0.0, 0.6, back + 0.08), dark)
	_box(root, Vector3(width - 0.2, 0.08, bed_len), Vector3(0.0, 0.95, bed_mid), dark)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.08, 0.5, bed_len), Vector3(side * (width * 0.5 - 0.05), 1.2, bed_mid), base)
	_box(root, Vector3(width - 0.2, 0.5, 0.08), Vector3(0.0, 1.2, back - 0.04), base)
	for x in [-0.85, 0.85]:
		for z in [bed_front + 0.15, back - 0.15]:
			_cylinder(root, 0.035, 1.2, Vector3(x, 1.55, z), dark)
	_box(root, Vector3(1.85, 0.05, 0.05), Vector3(0.0, 2.15, bed_front + 0.15), dark)
	_box(root, Vector3(1.85, 0.05, 0.05), Vector3(0.0, 2.15, back - 0.15), dark)
	_box(root, Vector3(1.7, 0.1, 0.1), Vector3(0.0, 2.2, back - 0.15), HEADLIGHT)


static func _loft_body(root: Node3D, spec: Dictionary) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for index in range(SECTIONS + 1):
		var t := float(index) / float(SECTIONS)
		rings.append(_ring(t, spec))
	for index in range(SECTIONS):
		for point in range(POINTS):
			var next_point := (point + 1) % POINTS
			var a: Dictionary = rings[index][point]
			var b: Dictionary = rings[index][next_point]
			var c: Dictionary = rings[index + 1][point]
			var d: Dictionary = rings[index + 1][next_point]
			_tri(st, a, b, d)
			_tri(st, a, d, c)
	for end in [0, SECTIONS]:
		var ring: Array = rings[end]
		var center := Vector3.ZERO
		for vertex in ring:
			center += vertex["pos"]
		center /= float(ring.size())
		var center_vertex := {"pos": center, "color": ring[0]["color"]}
		for point in range(POINTS):
			var next_point := (point + 1) % POINTS
			if end == 0:
				_tri(st, center_vertex, ring[point], ring[next_point])
			else:
				_tri(st, center_vertex, ring[next_point], ring[point])
	st.generate_normals()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.35
	material.metallic = 0.1
	mesh_instance.material_override = material
	root.add_child(mesh_instance)


static func _ring(t: float, spec: Dictionary) -> Array:
	var length: float = spec["length"]
	var height: float = spec["height"]
	var width: float = spec["width"]
	var slope: float = spec["slope"]
	var half_w := width * 0.5 * _width_profile(t)
	var bottom := 0.55
	var top := height * _top_profile(t, slope)
	var mid := (bottom + top) * 0.5
	var half_h := (top - bottom) * 0.5
	var z := lerpf(-length * 0.5, length * 0.5, t)
	var ring: Array = []
	for point in range(POINTS):
		var theta := TAU * float(point) / float(POINTS)
		var cos_t := cos(theta)
		var sin_t := sin(theta)
		var x := half_w * signf(cos_t) * pow(absf(cos_t), SUPERELLIPSE)
		var y := mid + half_h * signf(sin_t) * pow(absf(sin_t), SUPERELLIPSE)
		var pos := Vector3(x, y, z)
		ring.append({"pos": pos, "color": _paint(pos, t, spec)})
	return ring


static func _width_profile(t: float) -> float:
	var front := smoothstep(0.0, 0.12, t)
	var rear := 1.0 - 0.05 * smoothstep(0.9, 1.0, t)
	return (0.45 + 0.55 * front) * rear


static func _top_profile(t: float, slope: float) -> float:
	var windshield := smoothstep(0.0, 0.2, t)
	var rear := 1.0 - 0.04 * smoothstep(0.85, 1.0, t)
	return (1.0 - slope * (1.0 - windshield)) * rear


static func _paint(pos: Vector3, t: float, spec: Dictionary) -> Color:
	var width: float = spec["width"]
	var window_top: float = spec["window_top"]
	var window_bottom: float = spec["window_bottom"]
	var base: Color = spec["base"]
	var accent: Color = spec["accent"]
	var side := absf(pos.x) > width * 0.36
	if pos.y < 0.95:
		return SKIRT
	if side and t > 0.1 and t < 0.9 and pos.y > window_bottom and pos.y < window_top:
		return GLASS
	if t < 0.13 and not side and pos.y > 1.3 and pos.y < window_top + 0.1:
		return GLASS
	if side and pos.y > 2.0 and pos.y < 2.14:
		return accent
	if side and pos.y > 0.95 and pos.y < 1.08:
		return accent
	return base


static func _add_wheels(root: Node3D, spec: Dictionary) -> void:
	var length: float = spec["length"]
	var width: float = spec["width"]
	var axles: int = spec["axles"]
	var axle_positions := [-length * 0.5 + 1.2]
	axle_positions.append(length * 0.5 - 1.3)
	if axles == 2:
		axle_positions.append(length * 0.5 - 2.5)
	for z in axle_positions:
		for side in [-1.0, 1.0]:
			var pos := Vector3(side * (width * 0.5 - 0.05), 0.5, z)
			_cylinder(root, 0.5, 0.36, pos, TIRE)
			_cylinder(root, 0.28, 0.4, pos, RIM)
			var arch := MeshInstance3D.new()
			var arch_box := BoxMesh.new()
			arch_box.size = Vector3(0.18, 0.2, 1.3)
			arch.mesh = arch_box
			arch.material_override = _material(SKIRT)
			arch.position = Vector3(side * (width * 0.5 + 0.01), 1.05, z)
			root.add_child(arch)


static func _add_lights_and_trim(root: Node3D, spec: Dictionary) -> void:
	var length: float = spec["length"]
	var height: float = spec["height"]
	var width: float = spec["width"]
	var top := height * 0.98
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.34, 0.2, 0.06), Vector3(side * width * 0.33, 1.45, -length * 0.5 - 0.01), HEADLIGHT)
		_box(root, Vector3(0.3, 0.2, 0.06), Vector3(side * width * 0.33, 1.45, length * 0.5 + 0.01), TAIL_LIGHT)
		var mirror_y := height * 0.8
		_box(root, Vector3(0.2, 0.3, 0.1), Vector3(side * (width * 0.5 + 0.22), mirror_y, -length * 0.5 + 0.8), GLASS)
		_box(root, Vector3(0.08, 0.08, 0.5), Vector3(side * (width * 0.5 + 0.1), mirror_y, -length * 0.5 + 0.8), CHROME)
	_box(root, Vector3(width * 0.9, 0.3, 0.18), Vector3(0.0, 0.6, -length * 0.5 - 0.08), SKIRT)
	_box(root, Vector3(width * 0.8, 0.38, 0.05), Vector3(0.0, 1.0, -length * 0.5 - 0.02), SKIRT)
	_box(root, Vector3(width * 0.7, 0.45, 0.2), Vector3(0.0, 0.6, length * 0.5 + 0.08), SKIRT)
	_box(root, Vector3(width * 0.6, 0.35, 0.8), Vector3(0.0, top + 0.18, length * 0.25), CHROME)
	_box(root, Vector3(width * 0.6, 0.25, 0.04), Vector3(0.0, 1.05, -length * 0.5 - 0.03), Color(0.12, 0.12, 0.14))
	if spec.get("spoiler", false):
		_box(root, Vector3(width * 0.75, 0.2, 0.04), Vector3(0.0, 0.8, -length * 0.5 - 0.02), CHROME)
	_box(root, Vector3(width * 0.7, 0.08, 0.7), Vector3(0.0, top + 0.02, -length * 0.5 + 0.9), WHITE_TRIM)


static func _tri(st: SurfaceTool, a: Dictionary, b: Dictionary, c: Dictionary) -> void:
	for vertex in [a, b, c]:
		st.set_color(vertex["color"])
		st.add_vertex(vertex["pos"])


static func _cylinder(root: Node3D, radius: float, thickness: float, pos: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = thickness
	mesh_instance.mesh = cylinder
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	mesh_instance.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	root.add_child(mesh_instance)


static func _box(root: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	root.add_child(mesh_instance)
	return mesh_instance


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material


static func _build_tricycle(root: Node3D, spec: Dictionary) -> void:
	var length: float = spec["length"]
	var height: float = spec["height"]
	var width: float = spec["width"]
	var base: Color = spec["base"]
	var accent: Color = spec["accent"]
	_box(root, Vector3(width * 0.85, 0.28, length * 0.72), Vector3(0.0, 0.32, 0.0), accent)
	_box(root, Vector3(width, 0.72, length * 0.46), Vector3(0.0, 0.9, length * 0.14), base)
	_box(root, Vector3(width * 1.08, 0.08, length * 0.5), Vector3(0.0, height * 0.9, length * 0.14), accent)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.05, 0.5, length * 0.38), Vector3(side * (width * 0.5 + 0.01), 1.0, length * 0.14), GLASS)
	_box(root, Vector3(width * 0.8, 0.42, 0.05), Vector3(0.0, 1.0, -length * 0.12), GLASS)
	_box(root, Vector3(width * 0.5, 0.12, 0.18), Vector3(0.0, 0.8, -length * 0.5 - 0.02), accent)
	_cylinder(root, 0.33, 0.14, Vector3(0.0, 0.33, -length * 0.38), TIRE)
	_cylinder(root, 0.33, 0.14, Vector3(-width * 0.5 + 0.05, 0.33, length * 0.28), TIRE)
	_cylinder(root, 0.33, 0.14, Vector3(width * 0.5 - 0.05, 0.33, length * 0.28), TIRE)
