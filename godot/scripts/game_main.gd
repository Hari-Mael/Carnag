extends Node3D

const KM_TO_WORLD := 2.0
const ROAD_HALF_WIDTH := 4.0
const GRAVITY := 9.8
const COAST_DECELERATION_KMH_PER_S := 8.0
const ACCELERATION_KMH_PER_S := 25.0
const BRAKE_KMH_PER_S := 45.0
const TOP_SPEED_KMH := 90.0
const STEER_LATERAL_SPEED := 4.0
const CHASE_OFFSET := Vector3(0.0, 3.5, 9.0)
const COCKPIT_OFFSET := Vector3(0.0, 1.9, 0.6)
const LOOK_AHEAD := Vector3(0.0, 1.2, -8.0)
const JOURNAL_LINES := 6

var _sim: TaxiSimulation
var _rng := RandomNumberGenerator.new()
var _bus: CharacterBody3D
var _camera: Camera3D
var _cockpit_view := false
var _speed_kmh := 0.0
var _vehicle_speed_factor := 1.0
var _throttle := false
var _brake := false
var _steer := 0.0
var _total_km := 0.0
var _labels := {}
var _journal: Label
var _log_lines: Array = []


func _ready() -> void:
	_rng.randomize()
	var vehicle: Dictionary = GameData.vehicles()[0]
	_vehicle_speed_factor = float(vehicle["speed"])
	_sim = TaxiSimulation.new(GameData.circuits(), vehicle, _rng, GameData.road_traffic())
	_sim.log_message.connect(_on_log_message)
	_sim.game_over.connect(_on_game_over)
	_sim.journey_completed.connect(_on_journey_completed)
	var cities: Array = _sim.cities()
	_total_km = float(cities[cities.size() - 1]["km"])
	_build_world()
	_build_bus()
	_build_camera()
	_build_hud()
	_sync_visuals()


func _physics_process(delta: float) -> void:
	var can_drive := _sim.can_act() and not _sim.under_repair()
	var at_stop := _sim.remaining_km() <= GameData.ARRIVAL_TOLERANCE_KM
	var accelerate := (Input.is_action_pressed("ui_up") or _throttle) and can_drive and not at_stop
	var brake := Input.is_action_pressed("ui_down") or _brake or at_stop or not can_drive

	if accelerate:
		_speed_kmh = minf(_speed_kmh + ACCELERATION_KMH_PER_S * delta, TOP_SPEED_KMH * _vehicle_speed_factor)
	elif brake:
		_speed_kmh = maxf(0.0, _speed_kmh - BRAKE_KMH_PER_S * delta)
	else:
		_speed_kmh = maxf(0.0, _speed_kmh - COAST_DECELERATION_KMH_PER_S * delta)

	var steer_input := _steer
	if Input.is_action_pressed("ui_left"):
		steer_input -= 1.0
	if Input.is_action_pressed("ui_right"):
		steer_input += 1.0
	steer_input = clampf(steer_input, -1.0, 1.0)

	_sim.drive(_speed_kmh * delta / 3600.0)

	_bus.velocity.x = steer_input * STEER_LATERAL_SPEED * (_speed_kmh / TOP_SPEED_KMH)
	_bus.velocity.y -= GRAVITY * delta
	_bus.velocity.z = 0.0
	_bus.move_and_slide()
	_bus.position.x = clampf(_bus.position.x, -ROAD_HALF_WIDTH, ROAD_HALF_WIDTH)
	_bus.rotation.y = -steer_input * 0.15 * clampf(_speed_kmh / 40.0, 0.0, 1.0)
	_sync_visuals()


func _process(_delta: float) -> void:
	var offset: Vector3 = COCKPIT_OFFSET if _cockpit_view else CHASE_OFFSET
	_camera.global_position = _bus.global_transform * offset
	_camera.look_at(_bus.global_transform * LOOK_AHEAD, Vector3.UP)


func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	add_child(sun)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.55, 0.75, 0.95)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var road_length := _total_km * KM_TO_WORLD
	_add_solid_box(Vector3(400.0, 1.0, road_length + 200.0), Vector3(0.0, -0.5, -road_length * 0.5), Color(0.35, 0.6, 0.3))
	_add_visual_box(Vector3(10.0, 0.05, road_length + 40.0), Vector3(0.0, 0.03, -road_length * 0.5), Color(0.22, 0.22, 0.24))

	var cities: Array = _sim.cities()
	for city in cities:
		var label := Label3D.new()
		label.text = "%s · %s" % [String(city["name"]), String(city["region"])]
		label.pixel_size = 0.02
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(ROAD_HALF_WIDTH + 2.0, 3.0, -float(city["km"]) * KM_TO_WORLD)
		add_child(label)


func _build_bus() -> void:
	_bus = CharacterBody3D.new()
	var size := Vector3(2.4, 2.6, 6.0)
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(Color(0.85, 0.1, 0.1))
	mesh_instance.position = Vector3(0.0, size.y * 0.5, 0.0)
	_bus.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = Vector3(0.0, size.y * 0.5, 0.0)
	_bus.add_child(collision)
	add_child(_bus)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.current = true
	add_child(_camera)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := VBoxContainer.new()
	panel.position = Vector2(16.0, 16.0)
	layer.add_child(panel)
	for key in ["stop", "weather", "money", "fuel", "health", "speed", "passengers"]:
		var label := Label.new()
		panel.add_child(label)
		_labels[key] = label

	_journal = Label.new()
	_journal.position = Vector2(16.0, 260.0)
	layer.add_child(_journal)

	var controls := HBoxContainer.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(controls)
	_add_hold_button(controls, "◀", func(pressed: bool) -> void: _steer = -1.0 if pressed else 0.0)
	_add_hold_button(controls, "▶", func(pressed: bool) -> void: _steer = 1.0 if pressed else 0.0)
	_add_hold_button(controls, "Gaz", func(pressed: bool) -> void: _throttle = pressed)
	_add_hold_button(controls, "Frein", func(pressed: bool) -> void: _brake = pressed)
	_add_button(controls, "Arriver", func() -> void: _on_arrive_pressed())
	_add_button(controls, "Plein", func() -> void: _sim.refuel(100.0))
	_add_button(controls, "Réparer", func() -> void: _sim.repair(100.0))
	_add_button(controls, "Vue", func() -> void: _cockpit_view = not _cockpit_view)
	_add_button(controls, "Réserver", func() -> void: _on_book_pressed())


func _add_button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)


func _add_hold_button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.button_down.connect(action.bind(true))
	button.button_up.connect(action.bind(false))
	parent.add_child(button)


func _on_arrive_pressed() -> void:
	if _sim.arrive():
		_speed_kmh = 0.0


func _on_book_pressed() -> void:
	var cities: Array = _sim.cities()
	var destination: int = mini(_sim.current_step() + 2, cities.size() - 1)
	_sim.book_ticket("Passager %d" % (_sim.reservations().size() + 1), 1, destination, "guichet")


func _sync_visuals() -> void:
	_bus.position.z = -_sim.progress_fraction() * _total_km * KM_TO_WORLD
	var cities: Array = _sim.cities()
	var current: Dictionary = cities[_sim.current_step()]
	var next_name := "Terminus" if _sim.is_journey_completed() else String(cities[_sim.current_step() + 1]["name"])
	_labels["stop"].text = "%s (%s) → %s · %.1f km" % [String(current["name"]), String(current["region"]), next_name, _sim.remaining_km()]
	_labels["weather"].text = "Météo : %s" % String(_sim.current_weather()["label"])
	_labels["money"].text = "Argent : %d Ar" % _sim.money()
	_labels["fuel"].text = "Carburant : %.0f %%" % _sim.fuel()
	_labels["health"].text = "État : %.0f %%" % _sim.health()
	_labels["speed"].text = "Vitesse : %d km/h" % int(_speed_kmh)
	_labels["passengers"].text = "Passagers : %d / %d" % [_sim.reservations().size(), _sim.capacity()]


func _on_log_message(message: String) -> void:
	_log_lines.append(message)
	while _log_lines.size() > JOURNAL_LINES:
		_log_lines.pop_front()
	_journal.text = "\n".join(PackedStringArray(_log_lines))


func _on_game_over() -> void:
	_speed_kmh = 0.0


func _on_journey_completed() -> void:
	_speed_kmh = 0.0


func _add_solid_box(size: Vector3, pos: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _add_visual_box(size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	add_child(mesh_instance)


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
