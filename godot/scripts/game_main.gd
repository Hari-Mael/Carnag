extends Node3D

var _material_cache: Dictionary = {}

const KM_TO_WORLD := 2.0
const ROAD_HALF_WIDTH := 4.0
const GRAVITY := 9.8
const COAST_DECELERATION_KMH_PER_S := 8.0
const ACCELERATION_KMH_PER_S := 25.0
const BRAKE_KMH_PER_S := 45.0
const TOP_SPEED_KMH := 110.0
const STEER_LATERAL_SPEED := 4.0
const CHASE_OFFSET := Vector3(0.0, 3.5, 9.0)
const COCKPIT_OFFSET := Vector3(0.0, 1.9, 0.6)
const LOOK_AHEAD := Vector3(0.0, 1.2, -8.0)
const JOURNAL_LINES := 6
const DEFAULT_MONTH := 12
const GROUND_COLOR := Color(0.42, 0.72, 0.34)
const TIME_SCALE := 180.0
const MADAGASCAR_LATITUDE := -18.9
const MADAGASCAR_LONGITUDE := 47.5
var _limit_hinted := false
var _trip_panel: PanelContainer
var _booking_panel: PanelContainer

var _sim: TaxiSimulation
var _rng := RandomNumberGenerator.new()
var _world: Node3D
var _bus: CharacterBody3D
var _interior: BusInterior
var _camera: Camera3D
var _environment: Environment
var _sky: Sky3D
var _gearbox := Gearbox.new()
var _gear_label_text := ""
var _speed_gauge: SpeedGauge
var _path: RoadPath
var _crowd: ArrivalCrowd
var _lateral := 0.0
var _steer_yaw := 0.0
var _settings: GameSettings
var _settings_panel: SettingsPanel
var _radio_panel: RadioPanel
var _steer_buttons: HBoxContainer
var _mini_radio: MiniRadio
var _blink_left: UiRoundButton
var _blink_right: UiRoundButton
var _blink_hazard: UiRoundButton
var _blink_left_on := false
var _blink_right_on := false
var _hazard_on := false
var _blink_timer := 0.0
var _blink_phase := false
const BOARD_INTERVAL := 1.0
const PASSENGER_COLORS := [Color(0.9, 0.75, 0.2), Color(0.25, 0.55, 0.9), Color(0.85, 0.35, 0.35), Color(0.6, 0.4, 0.8)]
var _boarding_timer := 0.0
var _queue: Array = []
var _weather_fx: WeatherFx
var _steering_hud: SteeringWheelHud
var _view := 0
var _horn: AudioStreamPlayer
const VIEW_NAMES := ["Poursuite", "Cockpit", "Côté gauche", "Côté droit", "Drone"]
const VIEW_OFFSETS := [Vector3(0.0, 3.5, 9.0), Vector3(0.0, 1.9, 0.6), Vector3(-3.4, 1.8, 2.0), Vector3(3.4, 1.8, 2.0), Vector3(0.0, 16.0, 8.0)]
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
var _circuit_picker: OptionButton
var _station_picker: OptionButton
var _station_ids: Array = []
var _station_sign: Label3D
var _departure_picker: OptionButton
var _fuel_picker: OptionButton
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
	_apply_trip_selection()
	_total_km = _compute_total_km()
	_build_environment()
	_world = Node3D.new()
	add_child(_world)
	_build_world()
	_build_bus()
	_build_camera()
	_build_hud()
	_circuit_picker.select(TripSelection.circuit_index)
	_vehicle_picker.select(TripSelection.vehicle_index)
	_departure_picker.select(TripSelection.hour_index)
	_refresh_stations()
	_refresh_queue()
	_sync_visuals()


func _apply_trip_selection() -> void:
	var circuits: Array = GameData.circuits()
	_sim.select_circuit(String(circuits[TripSelection.circuit_index]["id"]))
	var vehicle: Dictionary = GameData.vehicles()[TripSelection.vehicle_index]
	_sim.select_vehicle(vehicle)
	_vehicle_speed_factor = float(vehicle["speed"])
	_sim.set_start_hour(float(TripSelection.HOURS[TripSelection.hour_index]))


func _add_design_hold(parent: Control, button: Button, action: Callable) -> void:
	button.button_down.connect(action.bind(true))
	button.button_up.connect(action.bind(false))
	parent.add_child(button)


func _physics_process(delta: float) -> void:
	var can_drive := _sim.can_drive() and _sim.has_departed()
	var at_stop := _sim.remaining_km() <= GameData.ARRIVAL_TOLERANCE_KM
	var gas := (Input.is_action_pressed("ui_up") or _throttle) and can_drive and not at_stop and not _gearbox.clutch_down()
	var brake := Input.is_action_pressed("ui_down") or _brake or at_stop or not can_drive
	var limit := _gearbox.max_speed_kmh(_vehicle_speed_factor)

	if brake:
		_speed_kmh = maxf(0.0, _speed_kmh - BRAKE_KMH_PER_S * delta)
	elif gas:
		_speed_kmh = minf(_speed_kmh + ACCELERATION_KMH_PER_S * delta, limit)
	else:
		_speed_kmh = maxf(0.0, _speed_kmh - COAST_DECELERATION_KMH_PER_S * delta)
	if _speed_kmh > limit:
		_speed_kmh = maxf(limit, _speed_kmh - COAST_DECELERATION_KMH_PER_S * delta)

	var steer_input := _steer
	if Input.is_action_pressed("ui_left"):
		steer_input -= 1.0
	if Input.is_action_pressed("ui_right"):
		steer_input += 1.0
	steer_input = clampf(steer_input, -1.0, 1.0)

	if not _gearbox.is_reverse():
		_sim.drive(_speed_kmh * delta * TIME_SCALE / 3600.0)
	if gas and not _gearbox.clutch_down() and not _gearbox.is_reverse() and _speed_kmh >= limit - 0.5 and _gearbox.gear() < Gearbox.GEAR_COUNT and not _limit_hinted:
		_limit_hinted = true
		_sim.log_message.emit("Rapport %d au maximum : embrayage + V+ pour accélérer." % _gearbox.gear())

	_lateral = clampf(_lateral + steer_input * STEER_LATERAL_SPEED * (_speed_kmh / TOP_SPEED_KMH) * delta, -ROAD_HALF_WIDTH, ROAD_HALF_WIDTH)
	_steer_yaw = -steer_input * 0.15 * clampf(_speed_kmh / 40.0, 0.0, 1.0)
	if _crowd != null:
		_crowd.update(delta, _bus_s(), _lateral, _speed_kmh)
	_interior.update_steering(steer_input)
	_steering_hud.set_steer(steer_input)
	_sync_visuals()


func _process(_delta: float) -> void:
	_update_blinkers(_delta)
	if _sim.waiting_to_board() > 0 and not _sim.has_departed():
		_boarding_timer -= _delta
		if _boarding_timer <= 0.0:
			_boarding_timer = BOARD_INTERVAL
			_board_one()
	var offset: Vector3 = VIEW_OFFSETS[_view]
	_camera.global_position = _bus.global_transform * offset
	_camera.look_at(_bus.global_transform * LOOK_AHEAD, Vector3.UP)
	_weather_fx.follow(_bus.global_position)
	var wheel := _settings.driving_mode == GameSettings.MODE_WHEEL
	_steering_hud.visible = wheel and _view != 1
	_steer_buttons.visible = not wheel


func _compute_total_km() -> float:
	var cities: Array = _sim.cities()
	return float(cities[cities.size() - 1]["km"])


func _build_environment() -> void:
	_sky = Sky3D.new()
	_sky.game_time_enabled = false
	_sky.current_time = _sim.clock_hour()
	_sky.fog_enabled = false
	add_child(_sky)
	if _sky.tod != null:
		_sky.tod.latitude = deg_to_rad(MADAGASCAR_LATITUDE)
		_sky.tod.longitude = deg_to_rad(MADAGASCAR_LONGITUDE)
	_environment = _sky.environment
	_weather_fx = WeatherFx.new()
	add_child(_weather_fx)
	_weather_fx.setup(_environment)


func _build_world() -> void:
	var road_length := _total_km * KM_TO_WORLD
	var cities: Array = _sim.cities()
	_path = RoadPath.create(_sim.active_circuit_id(), cities, KM_TO_WORLD)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = GROUND_COLOR
	var ground := _path.ribbon(-260.0, road_length + 260.0, -250.0, 250.0, 0.0, ground_material)
	_world.add_child(ground)
	var road := RoadBuilder.new()
	_world.add_child(road)
	road.build(road_length)
	_path.bend(road)

	var last_index := cities.size() - 1
	var urban_names: Array = []
	for index in range(cities.size()):
		var city: Dictionary = cities[index]
		var z := -float(city["km"]) * KM_TO_WORLD
		var important := index == 0 or index == last_index or bool(city["overnight"])
		if important:
			urban_names.append(String(city["name"]))
		var builder := CityBuilder.new()
		_world.add_child(builder)
		builder.build_city(String(city["name"]), z, important)
		if index == 0:
			_station_sign = builder.build_station_sign(z + 2.0, _selected_station_name())
		var label := Label3D.new()
		label.text = "%s · %s" % [String(city["name"]), String(city["region"])]
		label.pixel_size = 0.02
		label.font_size = 48
		label.outline_size = 12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(ROAD_HALF_WIDTH + 6.0, 9.0, z)
		builder.add_child(label)
		_path.bend(builder)

	var traffic := Traffic.new()
	_world.add_child(traffic)
	traffic.build(road_length, _path)

	var roadside := RoadsideBuilder.new()
	_world.add_child(roadside)
	roadside.build(_sim.active_circuit_id(), cities, _path, urban_names, KM_TO_WORLD, _sim.month())

	_crowd = ArrivalCrowd.new()
	_world.add_child(_crowd)
	_crowd.build(_path, cities, KM_TO_WORLD)


func _clear_world() -> void:
	for child in _world.get_children():
		child.queue_free()
	_crowd = null


func _build_bus() -> void:
	_bus = CharacterBody3D.new()
	add_child(_bus)
	_build_bus_parts()


func _build_bus_parts() -> void:
	var size := VehicleBuilder.build(_bus, String(_sim.vehicle()["id"]))
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, size.y, size.z)
	collision.shape = shape
	collision.position = Vector3(0.0, size.y * 0.5, 0.0)
	_bus.add_child(collision)
	_interior = BusInterior.new()
	_bus.add_child(_interior)
	_interior.build(_sim.capacity(), String(_sim.vehicle()["id"]))


func _rebuild_bus() -> void:
	for child in _bus.get_children():
		_bus.remove_child(child)
		child.free()
	_build_bus_parts()


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.current = true
	_camera.fov = 70.0
	add_child(_camera)


func _card() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.1, 0.72)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _build_hud() -> void:
	_settings = GameSettings.new()
	_settings.load_file()
	var layer := CanvasLayer.new()
	add_child(layer)

	var status := _card()
	status.offset_left = 12.0
	status.offset_top = 12.0
	status.custom_minimum_size = Vector2(380.0, 0.0)
	layer.add_child(status)
	var status_box := VBoxContainer.new()
	status_box.add_theme_constant_override("separation", 2)
	status.add_child(status_box)
	for key in ["stop", "weather", "money", "fuel", "health", "speed", "passengers", "month", "driver", "station", "gare", "belt", "gear", "parts"]:
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 12 if key == "parts" else 14)
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.7))
		label.add_theme_constant_override("outline_size", 3)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status_box.add_child(label)
		_labels[key] = label
	_labels["stop"].add_theme_font_size_override("font_size", 16)
	_labels["stop"].add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))

	_trip_panel = _card()
	_trip_panel.offset_left = 410.0
	_trip_panel.offset_top = 12.0
	_trip_panel.custom_minimum_size = Vector2(300.0, 0.0)
	_trip_panel.visible = false
	layer.add_child(_trip_panel)
	var trip_box := VBoxContainer.new()
	trip_box.add_theme_constant_override("separation", 6)
	_trip_panel.add_child(trip_box)
	_circuit_picker = OptionButton.new()
	for circuit in GameData.circuits():
		_circuit_picker.add_item(String(circuit["name"]))
	_circuit_picker.item_selected.connect(_on_circuit_selected)
	trip_box.add_child(_circuit_picker)
	_station_picker = OptionButton.new()
	_station_picker.item_selected.connect(_on_station_selected)
	trip_box.add_child(_station_picker)
	_vehicle_picker = OptionButton.new()
	for vehicle in GameData.vehicles():
		_vehicle_picker.add_item("%s (%d places)" % [String(vehicle["name"]), int(vehicle["capacity"])])
	_vehicle_picker.item_selected.connect(_on_vehicle_selected)
	trip_box.add_child(_vehicle_picker)
	_departure_picker = OptionButton.new()
	for hour in [7, 9, 11, 13, 15, 17]:
		_departure_picker.add_item("Départ %02dh00" % hour)
	_departure_picker.item_selected.connect(_on_departure_selected)
	trip_box.add_child(_departure_picker)
	_fuel_picker = OptionButton.new()
	for fuel_type in VehicleCondition.fuel_types():
		_fuel_picker.add_item("%s · %s Ar/L" % [VehicleCondition.fuel_label(String(fuel_type)), VehicleCondition.fuel_price_per_liter(String(fuel_type))])
	_fuel_picker.item_selected.connect(_on_fuel_selected)
	trip_box.add_child(_fuel_picker)

	var actions := _card()
	actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	actions.offset_left = -488.0
	actions.offset_top = 12.0
	actions.offset_right = -12.0
	layer.add_child(actions)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	actions.add_child(grid)
	_add_grid_button(grid, "Trajet", func() -> void: _trip_panel.visible = not _trip_panel.visible)
	_add_grid_button(grid, "Paramètres", func() -> void: _settings_panel.visible = not _settings_panel.visible)
	_add_grid_button(grid, "Départ", func() -> void: _on_depart_pressed())
	_add_grid_button(grid, "Garage", func() -> void: _on_garage_pressed())
	_add_grid_button(grid, "Porte", func() -> void: _on_arrive_pressed())
	_add_grid_button(grid, "Plein", func() -> void: _on_refuel_pressed())
	_add_grid_button(grid, "Réparer", func() -> void: _on_repair_pressed())
	_add_grid_button(grid, "Repas 1 h", func() -> void: _on_meal_pressed())
	_add_grid_button(grid, "Pause 15 min", func() -> void: _on_pause_pressed())
	_add_grid_button(grid, "Chauffeur", func() -> void: _on_driver_pressed())
	_add_grid_button(grid, "Vue", func() -> void: _on_view_pressed())
	_add_grid_button(grid, "Ceinture", func() -> void: _sim.toggle_belt())
	_add_grid_button(grid, "Klaxon", func() -> void: _on_horn_pressed())
	_add_grid_button(grid, "Réserver", func() -> void: _booking_panel.visible = not _booking_panel.visible)
	_add_grid_button(grid, "Carte", func() -> void: _toggle_map())

	_booking_panel = _card()
	_booking_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_booking_panel.offset_top = 12.0
	_booking_panel.offset_left = -190.0
	_booking_panel.offset_right = 190.0
	_booking_panel.visible = false
	layer.add_child(_booking_panel)
	_booking = BookingPanel.new()
	_booking.setup(_sim)
	_booking.booking_done.connect(_on_booking_done)
	_booking_panel.add_child(_booking)

	_horn = AudioStreamPlayer.new()
	_horn.stream = _make_horn_stream()
	_horn.volume_db = linear_to_db(maxf(0.0001, _settings.sfx_volume))
	add_child(_horn)

	var journal_panel := _card()
	journal_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	journal_panel.offset_left = -210.0
	journal_panel.offset_right = 210.0
	journal_panel.offset_top = -132.0
	journal_panel.offset_bottom = -12.0
	layer.add_child(journal_panel)
	_journal = Label.new()
	_journal.add_theme_font_size_override("font_size", 12)
	_journal.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_journal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal_panel.add_child(_journal)

	_steering_hud = SteeringWheelHud.new()
	_steering_hud.steer_dragged.connect(func(value: float) -> void: _steer = value if _settings.driving_mode == GameSettings.MODE_WHEEL else _steer)
	_steering_hud.visible = false
	layer.add_child(_steering_hud)

	var steer_buttons := HBoxContainer.new()
	steer_buttons.add_theme_constant_override("separation", 14)
	steer_buttons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	steer_buttons.offset_left = 18.0
	steer_buttons.offset_top = -170.0
	steer_buttons.offset_right = 300.0
	steer_buttons.offset_bottom = -20.0
	layer.add_child(steer_buttons)
	_steer_buttons = steer_buttons
	_add_design_hold(steer_buttons, UiRoundButton.create("left", 132.0), func(pressed: bool) -> void: _steer = -1.0 if pressed else 0.0)
	_add_design_hold(steer_buttons, UiRoundButton.create("right", 132.0), func(pressed: bool) -> void: _steer = 1.0 if pressed else 0.0)

	_speed_gauge = SpeedGauge.new()
	_speed_gauge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_speed_gauge.offset_left = -130.0
	_speed_gauge.offset_right = 130.0
	_speed_gauge.offset_top = -150.0
	_speed_gauge.offset_bottom = -20.0
	layer.add_child(_speed_gauge)

	var pedals := HBoxContainer.new()
	pedals.add_theme_constant_override("separation", 12)
	pedals.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	pedals.offset_left = -400.0
	pedals.offset_top = -220.0
	pedals.offset_right = -14.0
	pedals.offset_bottom = -14.0
	layer.add_child(pedals)
	var brake_column := VBoxContainer.new()
	brake_column.add_theme_constant_override("separation", 10)
	pedals.add_child(brake_column)
	_add_design_hold(brake_column, PedalButton.create("Embrayage", Vector2(150.0, 58.0)), func(pressed: bool) -> void: _on_clutch_changed(pressed))
	_add_design_hold(brake_column, PedalButton.create("FREIN", Vector2(150.0, 130.0)), func(pressed: bool) -> void: _brake = pressed)
	var gas_column := VBoxContainer.new()
	pedals.add_child(gas_column)
	_add_design_hold(gas_column, PedalButton.create("CONDUIRE", Vector2(170.0, 200.0)), func(pressed: bool) -> void: _throttle = pressed)

	var gear_lever := VBoxContainer.new()
	gear_lever.add_theme_constant_override("separation", 6)
	gear_lever.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	gear_lever.offset_left = -92.0
	gear_lever.offset_right = -14.0
	gear_lever.offset_top = -120.0
	gear_lever.offset_bottom = 120.0
	layer.add_child(gear_lever)
	_add_gear_button(gear_lever, "R", func() -> void: _on_reverse_pressed())

	_radio_panel = RadioPanel.new()
	_radio_panel.setup(_settings)
	_radio_panel.set_music_volume(_settings.music_volume)
	_radio_panel.visible = false
	_settings_panel = SettingsPanel.new()
	_settings_panel.setup(_settings, _radio_panel)
	_settings_panel.visible = false
	_settings_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_settings_panel.driving_mode_changed.connect(func(_mode: String) -> void: _apply_driving_mode())
	_settings_panel.volumes_changed.connect(_on_volumes_changed)
	layer.add_child(_settings_panel)
	_mini_radio = MiniRadio.new()
	_mini_radio.setup(_radio_panel, _settings.music_volume)
	_mini_radio.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_mini_radio.offset_left = 12.0
	_mini_radio.offset_top = -340.0
	_mini_radio.offset_right = 332.0
	_mini_radio.offset_bottom = -186.0
	layer.add_child(_mini_radio)
	var blinkers := HBoxContainer.new()
	blinkers.add_theme_constant_override("separation", 10)
	blinkers.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	blinkers.offset_left = 26.0
	blinkers.offset_top = -412.0
	blinkers.offset_right = 340.0
	blinkers.offset_bottom = -354.0
	layer.add_child(blinkers)
	_blink_left = UiRoundButton.create("left", 56.0)
	_blink_left.pressed.connect(func() -> void: _on_blinker_pressed("left"))
	blinkers.add_child(_blink_left)
	_blink_hazard = UiRoundButton.create("hazard", 56.0)
	_blink_hazard.pressed.connect(func() -> void: _on_blinker_pressed("hazard"))
	blinkers.add_child(_blink_hazard)
	_blink_right = UiRoundButton.create("right", 56.0)
	_blink_right.pressed.connect(func() -> void: _on_blinker_pressed("right"))
	blinkers.add_child(_blink_right)
	_apply_driving_mode()
	_map_layer = Control.new()
	_map_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_layer.visible = false
	layer.add_child(_map_layer)
	_map = RouteMap.new()
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_layer.add_child(_map)


func _add_grid_button(parent: Control, text: String, action: Callable) -> void:
	var button := UiKit.button(text, UiKit.BLUE, Vector2(112.0, 42.0), 14)
	button.pressed.connect(action)
	parent.add_child(button)


func _can_change_route() -> bool:
	return _sim.current_step() == 0 and _sim.reservations().is_empty() and _speed_kmh == 0.0 and _sim.progress_fraction() == 0.0


func _on_circuit_selected(index: int) -> void:
	var circuits: Array = GameData.circuits()
	if not _can_change_route():
		_circuit_picker.select(_circuit_index_of(_sim.active_circuit_id()))
		return
	_sim.select_circuit(String(circuits[index]["id"]))
	_total_km = _compute_total_km()
	_clear_world()
	_build_world()
	_bus.position = Vector3.ZERO
	_speed_kmh = 0.0
	_refresh_stations()
	_booking.refresh()


func _circuit_index_of(circuit_id: String) -> int:
	var circuits: Array = GameData.circuits()
	for index in range(circuits.size()):
		if String(circuits[index]["id"]) == circuit_id:
			return index
	return 0


func _refresh_stations() -> void:
	_station_picker.clear()
	_station_ids.clear()
	for station in Stations.for_circuit(_sim.active_circuit_id()):
		_station_picker.add_item(String(station["name"]))
		_station_ids.append(String(station["id"]))
	if _station_ids.size() > 0:
		_station_picker.select(0)
	if _station_sign != null:
		_station_sign.text = _selected_station_name()


func _selected_station_name() -> String:
	if _station_picker == null or _station_picker.item_count == 0:
		return ""
	return _station_picker.get_item_text(_station_picker.selected)


func _on_station_selected(index: int) -> void:
	if not _can_change_route():
		_refresh_stations()
		return
	if _station_sign != null:
		_station_sign.text = _selected_station_name()
	_sim.log_message.emit("Départ choisi : %s." % _selected_station_name())


func _add_button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)


func _add_gear_button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(60.0, 52.0)
	button.add_theme_font_size_override("font_size", 18)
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


func _make_walker(color: Color) -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.28
	capsule.height = 1.6
	body.mesh = capsule
	body.material_override = _material(color)
	body.position = Vector3(0.0, 0.9, 0.0)
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.19
	sphere.height = 0.38
	head.mesh = sphere
	head.material_override = _material(Color(0.55, 0.36, 0.22))
	head.position = Vector3(0.0, 1.8, 0.0)
	root.add_child(head)
	return root


func _queue_position(index: int) -> Vector3:
	return Vector3(6.0, 0.0, -3.0 - float(index) * 1.1)


func _refresh_queue() -> void:
	for node in _queue:
		node.queue_free()
	_queue.clear()
	for index in range(_sim.waiting_to_board()):
		var walker := _make_walker(PASSENGER_COLORS[index % PASSENGER_COLORS.size()])
		walker.position = _queue_position(index)
		add_child(walker)
		_queue.append(walker)


func _board_one() -> void:
	if _queue.is_empty() or not _sim.board_next():
		return
	var walker: Node3D = _queue.pop_front()
	for index in range(_queue.size()):
		var remaining: Node3D = _queue[index]
		remaining.position = _queue_position(index)
	var door := Vector3(1.25, 0.0, -1.2)
	var tween := create_tween()
	tween.tween_property(walker, "position", door, 1.2)
	tween.tween_callback(walker.queue_free)


func _on_blinker_pressed(side: String) -> void:
	if side == "hazard":
		_hazard_on = not _hazard_on
		_blink_left_on = false
		_blink_right_on = false
		_sim.log_message.emit("Feux de détresse " + ("allumés." if _hazard_on else "éteints."))
	elif side == "left":
		_blink_left_on = not _blink_left_on
		_blink_right_on = false
		_hazard_on = false
		_sim.log_message.emit("Clignotant gauche " + ("on." if _blink_left_on else "off."))
	else:
		_blink_right_on = not _blink_right_on
		_blink_left_on = false
		_hazard_on = false
		_sim.log_message.emit("Clignotant droit " + ("on." if _blink_right_on else "off."))


func _update_blinkers(delta: float) -> void:
	_blink_timer += delta
	if _blink_timer >= 0.45:
		_blink_timer = 0.0
		_blink_phase = not _blink_phase
	var amber := Color(1.0, 0.7, 0.1)
	var dim := Color(1.0, 1.0, 1.0, 0.55)
	_blink_left.modulate = amber if (_blink_left_on or _hazard_on) and _blink_phase else dim
	_blink_right.modulate = amber if (_blink_right_on or _hazard_on) and _blink_phase else dim
	_blink_hazard.modulate = Color(1.0, 0.25, 0.25) if _hazard_on and _blink_phase else dim


func _bus_s() -> float:
	return _sim.progress_fraction() * _total_km * KM_TO_WORLD


func _place_bus() -> void:
	if _path == null:
		_bus.position = Vector3(_lateral, 0.0, -_bus_s())
		return
	_bus.transform = _path.pose(_bus_s(), _lateral, 0.0, _steer_yaw)


func _apply_driving_mode() -> void:
	var wheel := _settings.driving_mode == GameSettings.MODE_WHEEL
	_steering_hud.visible = wheel and _view != 1
	_steer_buttons.visible = not wheel


func _on_volumes_changed(sfx: float, music: float) -> void:
	_horn.volume_db = linear_to_db(maxf(0.0001, sfx))
	_radio_panel.set_music_volume(music)


func _on_booking_done(message: String) -> void:
	if message.begins_with("Réservation confirmée"):
		_booking_panel.visible = false


func _on_clutch_changed(pressed: bool) -> void:
	_gearbox.set_clutch(pressed)
	if pressed:
		_gearbox.auto_select(_speed_kmh, _vehicle_speed_factor)


func _on_garage_pressed() -> void:
	if _sim.has_departed():
		_sim.log_message.emit("Le trajet a commencé : retour au garage impossible.")
		return
	get_tree().change_scene_to_file("res://scenes/garage.tscn")


func _on_depart_pressed() -> void:
	if _speed_kmh > 0.0:
		_sim.log_message.emit("Arrête le bus avant le départ.")
		return
	if _sim.depart_from_station():
		_refresh_queue()


func _on_arrive_pressed() -> void:
	if _sim.arrive():
		_speed_kmh = 0.0
		_booking.refresh()


func _on_departure_selected(index: int) -> void:
	var hour: float = [7.0, 9.0, 11.0, 13.0, 15.0, 17.0][index]
	if not _sim.set_start_hour(hour):
		_departure_picker.select(_departure_index_of(_sim.start_hour()))
		return
	_sky.current_time = _sim.clock_hour()


func _departure_index_of(hour: float) -> int:
	var hours: Array = [7.0, 9.0, 11.0, 13.0, 15.0, 17.0]
	return maxi(0, hours.find(hour))


func _on_fuel_selected(index: int) -> void:
	var fuel_types: Array = VehicleCondition.fuel_types()
	if not _sim.set_fuel_type(String(fuel_types[index])):
		_fuel_picker.select(maxi(0, fuel_types.find(_sim.fuel_type())))


func _on_reverse_pressed() -> void:
	if not _gearbox.toggle_reverse(_speed_kmh < 0.6):
		_sim.log_message.emit("Arrête-toi pour passer en marche arrière.")
		return
	_sim.log_message.emit("Marche arrière." if _gearbox.is_reverse() else "Marche avant.")


func _on_shift_pressed(up: bool) -> void:
	if not _gearbox.clutch_down():
		_sim.log_message.emit("Maintiens l'Embrayage pour changer de rapport.")
		return
	var changed := _gearbox.shift_up() if up else _gearbox.shift_down()
	if changed:
		_limit_hinted = false
		_sim.log_message.emit("Rapport %d (max %d km/h)." % [_gearbox.gear(), int(_gearbox.max_speed_kmh(_vehicle_speed_factor))])


func _on_view_pressed() -> void:
	_view = (_view + 1) % VIEW_NAMES.size()
	_sim.log_message.emit("Vue : %s." % VIEW_NAMES[_view])


func _on_horn_pressed() -> void:
	_horn.play()
	_sim.log_message.emit("📯 POOON !")


func _make_horn_stream() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.6)
	var data := PackedByteArray()
	data.resize(count * 2)
	for index in range(count):
		var time := float(index) / float(rate)
		var fade := 1.0 - float(index) / float(count)
		var sample := (sin(TAU * 392.0 * time) + sin(TAU * 494.0 * time)) * 0.25 * fade
		data.encode_s16(index * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream


func _on_meal_pressed() -> void:
	if _speed_kmh > 0.0:
		_sim.log_message.emit("Arrête le bus pour le repas.")
		return
	_sim.take_meal()


func _on_pause_pressed() -> void:
	if _speed_kmh > 0.0:
		_sim.log_message.emit("Arrête le bus pour la pause.")
		return
	_sim.take_pause()


func _on_driver_pressed() -> void:
	if _speed_kmh > 0.0:
		_sim.log_message.emit("Arrête le bus pour changer de chauffeur.")
		return
	_sim.change_driver()


func _format_minutes(minutes: float) -> String:
	var total := int(ceil(minutes))
	return "%dh%02d" % [total / 60, total % 60]


func _on_refuel_pressed() -> void:
	if _speed_kmh > 0.0:
		_sim.log_message.emit("Arrête-toi dans une station pour le plein.")
		return
	_sim.refuel(100.0)


func _on_repair_pressed() -> void:
	if _speed_kmh > 0.0:
		_sim.log_message.emit("Arrête-toi au garage pour réparer.")
		return
	_sim.repair(100.0)


func _on_vehicle_selected(index: int) -> void:
	var vehicles: Array = GameData.vehicles()
	if _sim.select_vehicle(vehicles[index]):
		_vehicle_speed_factor = float(vehicles[index]["speed"])
		_rebuild_bus()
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
	_place_bus()
	_sky.current_time = _sim.clock_hour()
	_apply_weather_visuals()
	_interior.update_passengers(_sim.reservations().size())
	_interior.update_dashboard(_speed_kmh, _sim.fuel(), _sim.health())
	var cities: Array = _sim.cities()
	var current: Dictionary = cities[_sim.current_step()]
	var next_name := "Terminus" if _sim.is_journey_completed() else String(cities[_sim.current_step() + 1]["name"])
	_labels["stop"].text = "%s (%s) → %s · %.1f km" % [String(current["name"]), String(current["region"]), next_name, _sim.remaining_km()]
	_labels["weather"].text = "Météo : %s" % String(_sim.current_weather()["label"])
	_labels["money"].text = "Argent : %d Ar" % _sim.money()
	_labels["fuel"].text = "Carburant : %.1f / %.0f L (%.0f %%)" % [_sim.fuel_liters(), _sim.fuel_reservoir(), _sim.fuel()]
	_labels["health"].text = "État : %.0f %%" % _sim.health()
	_labels["speed"].text = "Vitesse : %d km/h" % int(_speed_kmh)
	_speed_gauge.set_values(_speed_kmh, _gearbox.max_speed_kmh(_vehicle_speed_factor))
	if _sim.has_departed():
		_labels["gare"].text = "En route · %d à bord" % _sim.boarded_count()
	else:
		_labels["gare"].text = "Gare : %d à monter · %d à bord" % [_sim.waiting_to_board(), _sim.boarded_count()]
	if _queue.size() != _sim.waiting_to_board() and not _sim.has_departed():
		_refresh_queue()
	_labels["passengers"].text = "Passagers : %d / %d" % [_sim.reservations().size(), _sim.capacity()]
	_labels["month"].text = "Mois du voyage : %d" % _sim.month()
	var alerte := ""
	if _sim.meal_due():
		alerte = "  ⚠ REPAS OBLIGATOIRE"
	elif _sim.pause_due():
		alerte = "  ⚠ PAUSE OBLIGATOIRE"
	_labels["parts"].text = "Moteur %.0f · Huile %.0f · Freins %.0f · Pneus %.0f\nBatterie %.0f · Refroid. %.0f · Embrayage %.0f · Suspension %.0f" % [
		_sim.part("Moteur"), _sim.part("Huile"), _sim.part("Freins"), _sim.part("Pneus"),
		_sim.part("Batterie"), _sim.part("Refroidissement"), _sim.part("Embrayage"), _sim.part("Suspension")]
	_labels["gear"].text = "%s · max %d km/h%s" % [_gearbox.label(), int(_gearbox.max_speed_kmh(_vehicle_speed_factor)), " · embrayage" if _gearbox.clutch_down() else ""]
	_labels["station"].text = "Station ici : oui" if _sim.is_station_here() else "Station ici : non (stations toutes les 2 régions)"
	var belt_warning := _sim.belt_fastened() or _speed_kmh < 30.0
	_labels["belt"].text = "Ceinture : mise" if _sim.belt_fastened() else "Ceinture : non mise"
	if not belt_warning:
		_labels["belt"].text += "  ⚠ ATTACHE-TOI !"
	_labels["driver"].text = "Chauffeur %d · fatigue %.0f %% · repas dans %s · pause dans %s%s" % [
		_sim.driver_index() + 1, _sim.driver_fatigue(),
		_format_minutes(_sim.minutes_until_meal()), _format_minutes(_sim.minutes_until_pause()), alerte]


func _on_log_message(message: String) -> void:
	if _journal == null:
		return
	_log_lines.append(message)
	while _log_lines.size() > JOURNAL_LINES:
		_log_lines.pop_front()
	_journal.text = "\n".join(PackedStringArray(_log_lines))


func _on_game_over() -> void:
	_speed_kmh = 0.0


func _on_journey_completed() -> void:
	_speed_kmh = 0.0


func _add_solid_box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = SurfaceTextures.grass()
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	_world.add_child(body)
	return mesh_instance


func _material(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _material_cache.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		_material_cache[key] = material
	return _material_cache[key]
