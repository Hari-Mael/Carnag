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
const DEFAULT_MONTH := 12
const BUS_SIZE := Vector3(2.4, 2.8, 6.2)
const GROUND_COLOR := Color(0.42, 0.72, 0.34)
const BUS_RED := Color(0.86, 0.12, 0.12)
const BUS_WHITE := Color(0.96, 0.96, 0.96)

var _sim: TaxiSimulation
var _rng := RandomNumberGenerator.new()
var _bus: CharacterBody3D
var _interior: BusInterior
var _camera: Camera3D
var _environment: Environment
var _weather_fx: WeatherFx
var _steering_hud: SteeringWheelHud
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
var _vehicle_picker: OptionButton
var _booking: BookingPanel
var _map: RouteMap
var _map_layer: Control
var _last_weather_id := ""


func _ready() -> void:
	_rng.randomize()
	var vehicle: Dictionary = GameData.vehicles()[0]
	_vehicle_speed_factor = float(vehicle["speed"])
	_sim = TaxiSimulation.new(GameData.circuits(), vehicle, _rng, GameData.road_traffic(), GameData.GAUGE_MAX, DEFAULT_MONTH)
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
	_interior.update_steering(steer_input)
	_steering_hud.set_steer(steer_input)
	_sync_visuals()


func _process(_delta: float) -> void:
	var offset: Vector3 = COCKPIT_OFFSET if _cockpit_view else CHASE_OFFSET
	_camera.global_position = _bus.global_transform * offset
	_camera.look_at(_bus.global_transform * LOOK_AHEAD, Vector3.UP)
	_weather_fx.follow(_bus.global_position)
	_steering_hud.visible = not _cockpit_view


func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.22, 0.52, 0.9)
	sky_material.sky_horizon_color = Color(0.7, 0.87, 1.0)
	sky_material.ground_horizon_color = Color(0.55, 0.75, 0.5)
	sky_material.ground_bottom_color = Color(0.3, 0.5, 0.25)
	var sky := Sky.new()
	sky.sky_material = sky_material

	_environment = Environment.new()
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = sky
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_environment.ambient_light_energy = 0.8
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	add_child(world_environment)

	_weather_fx = WeatherFx.new()
	add_child(_weather_fx)
	_weather_fx.setup(_environment)

	var road_length := _total_km * KM_TO_WORLD
	_add_solid_box(Vector3(500.0, 1.0, road_length + 260.0), Vector3(0.0, -0.5, -road_length * 0.5), GROUND_COLOR)
	var road := RoadBuilder.new()
	add_child(road)
	road.build(road_length)

	var cities: Array = _sim.cities()
	var last_index := cities.size() - 1
	for index in range(cities.size()):
		var city: Dictionary = cities[index]
		var z := -float(city["km"]) * KM_TO_WORLD
		var important := index == 0 or index == last_index or bool(city["overnight"])
		var builder := CityBuilder.new()
		add_child(builder)
		builder.build_city(String(city["name"]), z, important)
		var label := Label3D.new()
		label.text = "%s · %s" % [String(city["name"]), String(city["region"])]
		label.pixel_size = 0.02
		label.font_size = 48
		label.outline_size = 12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(ROAD_HALF_WIDTH + 6.0, 9.0, z)
		add_child(label)

	var traffic := Traffic.new()
	add_child(traffic)
	traffic.build(road_length)


func _build_bus() -> void:
	_bus = CharacterBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = BUS_SIZE
	collision.shape = shape
	collision.position = Vector3(0.0, BUS_SIZE.y * 0.5, 0.0)
	_bus.add_child(collision)

	var body_height := BUS_SIZE.y
	_add_bus_part(Vector3(BUS_SIZE.x, 0.35, BUS_SIZE.z), Vector3(0.0, 0.25, 0.0), Color(0.2, 0.2, 0.22))
	_add_bus_part(Vector3(BUS_SIZE.x, 0.25, BUS_SIZE.z), Vector3(0.0, body_height, 0.0), BUS_RED)
	_add_bus_part(Vector3(BUS_SIZE.x, 0.3, BUS_SIZE.z), Vector3(0.0, body_height + 0.12, 0.0), BUS_WHITE)
	_add_bus_part(Vector3(0.12, body_height - 0.6, BUS_SIZE.z), Vector3(BUS_SIZE.x * 0.5, body_height * 0.5 + 0.2, 0.0), BUS_RED)
	_add_bus_part(Vector3(0.12, body_height - 0.6, BUS_SIZE.z), Vector3(-BUS_SIZE.x * 0.5, body_height * 0.5 + 0.2, 0.0), BUS_RED)
	_add_bus_part(Vector3(BUS_SIZE.x - 0.2, body_height - 0.6, 0.12), Vector3(0.0, body_height * 0.5 + 0.2, -BUS_SIZE.z * 0.5), BUS_RED)
	_add_bus_part(Vector3(BUS_SIZE.x - 0.2, body_height - 0.6, 0.12), Vector3(0.0, body_height * 0.5 + 0.2, BUS_SIZE.z * 0.5), BUS_RED)
	for side in [-1.0, 1.0]:
		_add_bus_part(Vector3(0.06, 1.0, BUS_SIZE.z - 1.0), Vector3(side * (BUS_SIZE.x * 0.5 + 0.02), 1.7, 0.0), Color(0.16, 0.22, 0.28))
		_add_bus_part(Vector3(0.06, 1.0, BUS_SIZE.z - 1.0), Vector3(side * (BUS_SIZE.x * 0.5 + 0.02), 3.3, 0.0), Color(0.16, 0.22, 0.28))
		_add_bus_part(Vector3(0.07, 0.18, BUS_SIZE.z + 0.1), Vector3(side * (BUS_SIZE.x * 0.5 + 0.03), 2.6, 0.0), BUS_WHITE)
	_add_bus_part(Vector3(BUS_SIZE.x - 0.3, 0.5, 0.08), Vector3(0.0, 1.2, -BUS_SIZE.z * 0.5 - 0.02), Color(0.14, 0.18, 0.22))
	for side in [-1.0, 1.0]:
		_add_bus_part(Vector3(0.3, 0.25, 0.1), Vector3(side * 0.8, 0.9, -BUS_SIZE.z * 0.5 - 0.06), Color(1.0, 0.95, 0.6))
	for x in [-1.0, 1.0]:
		for z in [-2.0, 2.0]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.5
			cylinder.bottom_radius = 0.5
			cylinder.height = 0.35
			wheel.mesh = cylinder
			wheel.material_override = _material(Color(0.07, 0.07, 0.07))
			wheel.position = Vector3(x * (BUS_SIZE.x * 0.5 - 0.1), 0.5, z)
			wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			_bus.add_child(wheel)

	_interior = BusInterior.new()
	_bus.add_child(_interior)
	_interior.build(_sim.capacity())
	add_child(_bus)


func _add_bus_part(size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = _material(color)
	mesh_instance.position = pos
	_bus.add_child(mesh_instance)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 70.0
	add_child(_camera)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var panel := VBoxContainer.new()
	panel.position = Vector2(16.0, 16.0)
	layer.add_child(panel)
	for key in ["stop", "weather", "money", "fuel", "health", "speed", "passengers", "month"]:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 4)
		panel.add_child(label)
		_labels[key] = label

	_vehicle_picker = OptionButton.new()
	for vehicle in GameData.vehicles():
		_vehicle_picker.add_item("%s (%d places)" % [String(vehicle["name"]), int(vehicle["capacity"])])
	_vehicle_picker.item_selected.connect(_on_vehicle_selected)
	panel.add_child(_vehicle_picker)

	_journal = Label.new()
	_journal.position = Vector2(16.0, 330.0)
	_journal.add_theme_font_size_override("font_size", 14)
	_journal.add_theme_color_override("font_outline_color", Color.BLACK)
	_journal.add_theme_constant_override("outline_size", 4)
	layer.add_child(_journal)

	_steering_hud = SteeringWheelHud.new()
	_steering_hud.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_steering_hud.offset_left = 16.0
	_steering_hud.offset_top = -300.0
	_steering_hud.offset_right = 236.0
	_steering_hud.offset_bottom = -80.0
	layer.add_child(_steering_hud)

	var steer_buttons := HBoxContainer.new()
	steer_buttons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	steer_buttons.offset_left = 16.0
	steer_buttons.offset_top = -72.0
	steer_buttons.offset_right = 236.0
	steer_buttons.offset_bottom = -16.0
	layer.add_child(steer_buttons)
	_add_hold_button(steer_buttons, "◀", func(pressed: bool) -> void: _steer = -1.0 if pressed else 0.0, Vector2(100.0, 56.0))
	_add_hold_button(steer_buttons, "▶", func(pressed: bool) -> void: _steer = 1.0 if pressed else 0.0, Vector2(100.0, 56.0))

	var pedals := VBoxContainer.new()
	pedals.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	pedals.offset_left = -200.0
	pedals.offset_top = -260.0
	pedals.offset_right = -16.0
	pedals.offset_bottom = -16.0
	layer.add_child(pedals)
	_add_hold_button(pedals, "GAZ", func(pressed: bool) -> void: _throttle = pressed, Vector2(184.0, 130.0))
	_add_hold_button(pedals, "Frein", func(pressed: bool) -> void: _brake = pressed, Vector2(184.0, 70.0))

	_booking = BookingPanel.new()
	_booking.setup(_sim)
	_booking.visible = false
	_booking.position = Vector2(16.0, 480.0)
	layer.add_child(_booking)

	_map_layer = Control.new()
	_map_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_layer.visible = false
	layer.add_child(_map_layer)
	_map = RouteMap.new()
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_layer.add_child(_map)

	var actions := VBoxContainer.new()
	actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	actions.offset_left = -170.0
	actions.offset_top = 16.0
	actions.offset_right = -16.0
	layer.add_child(actions)
	_add_button(actions, "Arriver", func() -> void: _on_arrive_pressed())
	_add_button(actions, "Plein", func() -> void: _sim.refuel(100.0))
	_add_button(actions, "Réparer", func() -> void: _sim.repair(100.0))
	_add_button(actions, "Vue", func() -> void: _cockpit_view = not _cockpit_view)
	_add_button(actions, "Réserver", func() -> void: _booking.visible = not _booking.visible)
	_add_button(actions, "Carte", func() -> void: _toggle_map())


func _add_button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)


func _add_hold_button(parent: Control, text: String, action: Callable, min_size: Vector2) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", 22)
	button.button_down.connect(action.bind(true))
	button.button_up.connect(action.bind(false))
	parent.add_child(button)


func _on_arrive_pressed() -> void:
	if _sim.arrive():
		_speed_kmh = 0.0
		_booking.refresh()


func _on_vehicle_selected(index: int) -> void:
	var vehicles: Array = GameData.vehicles()
	if _sim.select_vehicle(vehicles[index]):
		_vehicle_speed_factor = float(vehicles[index]["speed"])
		_interior.build(_sim.capacity())
		_interior.update_passengers(_sim.reservations().size())
	else:
		_vehicle_picker.select(_vehicle_index_of(_sim.vehicle()))


func _vehicle_index_of(vehicle: Dictionary) -> int:
	var vehicles: Array = GameData.vehicles()
	for index in range(vehicles.size()):
		if String(vehicles[index]["id"]) == String(vehicle["id"]):
			return index
	return 0


func _toggle_map() -> void:
	_map_layer.visible = not _map_layer.visible
	if _map_layer.visible:
		var circuit_regions: Array = []
		for city in _sim.cities():
			circuit_regions.append(String(city["region"]))
		_map.set_data(Regions.all(), circuit_regions, String(_sim.cities()[_sim.current_step()]["region"]))


func _apply_weather_visuals() -> void:
	var weather_id := String(_sim.current_weather()["id"])
	if weather_id != _last_weather_id:
		_last_weather_id = weather_id
		_weather_fx.apply(weather_id)


func _sync_visuals() -> void:
	_bus.position.z = -_sim.progress_fraction() * _total_km * KM_TO_WORLD
	_apply_weather_visuals()
	_interior.update_passengers(_sim.reservations().size())
	_interior.update_dashboard(_speed_kmh, _sim.fuel(), _sim.health())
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
	_labels["month"].text = "Mois du voyage : %d" % _sim.month()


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


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
