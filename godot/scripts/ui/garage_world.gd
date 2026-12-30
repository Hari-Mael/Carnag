class_name GarageWorld
extends Node3D

var _turntable: Node3D
var _holder: Node3D


func _ready() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("1b2233")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("cfd8ee")
	environment.ambient_light_energy = 0.3
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.light_energy = 0.45
	sun.shadow_enabled = true
	add_child(sun)
	for x in [-6.0, 0.0, 6.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 5.0, -1.0)
		lamp.light_color = Color("fff1d6")
		lamp.light_energy = 0.35
		lamp.omni_range = 11.0
		add_child(lamp)

	_box(Vector3(40, 0.2, 30), Vector3(0, -0.1, 0), Color("5d5955"), 0.35)
	_box(Vector3(34, 3.2, 0.3), Vector3(0, 1.6, -8), Color("1d467f"))
	_box(Vector3(34, 5.0, 0.3), Vector3(0, 5.7, -8.1), Color("b3a78e"))
	for index in range(-22, 23):
		_box(Vector3(0.12, 3.2, 0.12), Vector3(index * 0.75, 1.6, -7.8), Color("2d5793"))
	for index in range(-3, 4):
		_box(Vector3(0.3, 8.2, 0.35), Vector3(index * 5.0, 4.1, -7.7), Color("33363d"))
	_box(Vector3(34, 0.3, 0.4), Vector3(0, 3.3, -7.7), Color("33363d"))
	for x in [-9.5, 9.5]:
		_box(Vector3(2.4, 1.0, 1.0), Vector3(x, 0.5, -6.8), Color("b4232f"))
		_box(Vector3(2.6, 0.12, 1.2), Vector3(x, 1.06, -6.8), Color("23262d"))
		for stack in range(3):
			_cylinder(0.55, 0.3, Vector3(x - signf(x) * 2.0, 0.16 + stack * 0.32, -6.6), Color("17181b"))
	_luggage()
	var probe := ReflectionProbe.new()
	probe.size = Vector3(30, 12, 24)
	probe.position = Vector3(0, 4, 0)
	probe.box_projection = true
	probe.interior = true
	add_child(probe)
	_sign("DÉPARTS\nToliara · Toamasina\nMahajanga · Tolagnaro", Vector3(-7.4, 2.5, -7.3), Color("10243d"), 46)
	_sign("MON GARAGE", Vector3(-3.0, 4.5, -7.3), Color("5b1e8c"), 96)
	_sign("CARNAG", Vector3(5.5, 4.9, -7.3), Color("ff39b5"), 140)

	_cylinder(3.9, 0.16, Vector3(0, 0.08, 0), Color("9ea3ad"))
	_cylinder(3.55, 0.2, Vector3(0, 0.1, 0), Color("3c4049"))
	_turntable = Node3D.new()
	_turntable.position.y = 0.2
	_turntable.rotation.y = deg_to_rad(55.0)
	add_child(_turntable)

	var camera := Camera3D.new()
	camera.fov = 42.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 3.1, 10.2), Vector3(0, 1.3, 0), Vector3.UP)
	camera.current = true


func _process(delta: float) -> void:
	_turntable.rotation.y += delta * 0.2


func show_vehicle(vehicle_id: String) -> void:
	if _holder != null:
		_holder.queue_free()
	_holder = Node3D.new()
	_turntable.add_child(_holder)
	var bounds := VehicleBuilder.build(_holder, vehicle_id)
	_holder.scale = Vector3.ONE * minf(1.0, 6.0 / maxf(bounds.z, 0.1))


func _luggage() -> void:
	var colors := [Color("8a3b1f"), Color("1f5c4a"), Color("2b3a67"), Color("b5892f")]
	var spots := [Vector3(5.3, 0.45, -0.6), Vector3(6.2, 0.35, 0.2), Vector3(5.5, 1.15, -0.6), Vector3(-5.8, 0.4, -0.4)]
	var sizes := [Vector3(1.2, 0.9, 0.6), Vector3(0.9, 0.7, 0.55), Vector3(0.9, 0.5, 0.5), Vector3(1.1, 0.8, 0.7)]
	for index in range(spots.size()):
		_box(sizes[index], spots[index], colors[index], 0.6)
		_box(Vector3(sizes[index].x * 0.4, 0.08, 0.1), spots[index] + Vector3(0, sizes[index].y * 0.5 + 0.05, 0), Color("17181b"))


func _box(dimensions: Vector3, at: Vector3, color: Color, roughness: float = 0.8) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	_instance(mesh, at, color, roughness)


func _cylinder(radius: float, height: float, at: Vector3, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 48
	_instance(mesh, at, color, 0.5)


func _instance(mesh: Mesh, at: Vector3, color: Color, roughness: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	add_child(instance)


func _sign(text: String, at: Vector3, color: Color, font_size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = UiKit.font(900)
	label.font_size = font_size
	label.pixel_size = 0.01
	label.modulate = color
	label.outline_size = 24
	label.outline_modulate = Color.WHITE
	label.position = at
	add_child(label)
