class_name RoadScenery
extends Node3D

const EDGE := 7.4
const PLATEAU := 45.0
const FOOT := 60.0
const CHUNK := 120.0
const RAIL_STEP := 2.0
const RAIL_LATERAL := 7.8
const RAIL_CURVE := 0.35
const TREE_STEP := 14.0


func build(path: RoadPath, ground_color: Color) -> void:
	_build_terrain(path, ground_color)
	var props := Node3D.new()
	add_child(props)
	_build_rails(props, path)
	_build_trees(props, path)
	MeshBaker.bake(props)


func _build_terrain(path: RoadPath, ground_color: Color) -> void:
	var grass := _two_sided(ground_color)
	var laterite := _two_sided(Color("9a4a2c"))
	var start := 0.0
	while start < path.length:
		var finish := minf(start + CHUNK, path.length)
		for side: float in [-1.0, 1.0]:
			add_child(_strip(path, start, finish, side * EDGE, side * PLATEAU, false, grass))
			add_child(_strip(path, start, finish, side * PLATEAU, side * FOOT, true, laterite))
		start = finish


func _strip(path: RoadPath, from: float, to: float, inner: float, outer: float, to_ground: bool, material: Material) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(1, ceili((to - from) / 4.0))
	for index: int in range(steps):
		var near := lerpf(from, to, float(index) / float(steps))
		var far := lerpf(from, to, float(index + 1) / float(steps))
		var near_outer := -path.elevation(near) - 0.02 if to_ground else 0.02
		var far_outer := -path.elevation(far) - 0.02 if to_ground else 0.02
		var a := path.point(near, inner, 0.02)
		var b := path.point(far, inner, 0.02)
		var c := path.point(near, outer, near_outer)
		var d := path.point(far, outer, far_outer)
		for corner: Vector3 in [a, b, c, b, d, c]:
			surface.set_normal(Vector3.UP)
			surface.add_vertex(corner)
	var instance := MeshInstance3D.new()
	instance.mesh = surface.commit()
	instance.material_override = material
	return instance


func _build_rails(parent: Node3D, path: RoadPath) -> void:
	var red := WorldKit.flat(Color("c4231f"))
	var yellow := WorldKit.flat(Color("f2c417"))
	var s := 0.0
	var index := 0
	while s < path.length:
		var bend := path.curvature(s) * RoadPath.MIN_RADIUS
		if absf(bend) > RAIL_CURVE and path.is_open_road(s):
			var block := WorldKit.box(parent, Vector3(0.35, 0.8, RAIL_STEP * 0.95), Vector3.ZERO, red if index % 2 == 0 else yellow)
			block.transform = path.pose(s, -signf(bend) * RAIL_LATERAL, 0.4)
		s += RAIL_STEP
		index += 1


func _build_trees(parent: Node3D, path: RoadPath) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var trunk := WorldKit.flat(Color("b9ab93"))
	var leaves := WorldKit.flat(Color("3e6b45"))
	var s := 0.0
	while s < path.length:
		if path.is_open_road(s):
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var lateral := side * rng.randf_range(12.0, 30.0)
			var size := rng.randf_range(5.0, 8.0)
			WorldKit.cylinder(parent, 0.22, 0.14, size, path.point(s, lateral, size * 0.5), trunk)
			WorldKit.cylinder(parent, 1.5, 0.3, size * 0.55, path.point(s, lateral, size), leaves)
		s += TREE_STEP


func _two_sided(color: Color) -> StandardMaterial3D:
	var material := WorldKit.flat(color).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material
