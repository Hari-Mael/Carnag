class_name MeshBaker
extends RefCounted

const CELL := 48.0


static func bake(root: Node3D) -> void:
	var groups := {}
	var merged: Array = []
	_collect(root, Transform3D.IDENTITY, groups, merged)
	for key in groups:
		var cell: Vector2i = key[0]
		var material: Material = key[1]
		var reach: float = key[2]
		var origin := Vector3((cell.x + 0.5) * CELL, 0.0, (cell.y + 0.5) * CELL)
		var surface := SurfaceTool.new()
		for part in groups[key]:
			var transform: Transform3D = part[1]
			transform.origin -= origin
			surface.append_from(part[0], 0, transform)
		var instance := MeshInstance3D.new()
		instance.mesh = surface.commit()
		instance.material_override = material
		instance.position = origin
		if reach > 0.0:
			instance.visibility_range_end = reach + CELL * 0.7
		root.add_child(instance)
	for mesh in merged:
		mesh.get_parent().remove_child(mesh)
		mesh.free()


static func _collect(node: Node3D, transform: Transform3D, groups: Dictionary, merged: Array) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		var part := child as Node3D
		var global := transform * part.transform
		var instance := part as MeshInstance3D
		if instance != null and instance.material_override != null and instance.mesh is PrimitiveMesh and instance.get_child_count() == 0:
			var key := [Vector2i(floori(global.origin.x / CELL), floori(global.origin.z / CELL)), instance.material_override, instance.visibility_range_end]
			if not groups.has(key):
				groups[key] = []
			groups[key].append([instance.mesh, global])
			merged.append(instance)
		else:
			_collect(part, global, groups, merged)
