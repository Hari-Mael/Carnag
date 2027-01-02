extends Node3D

const KM_TO_WORLD := 2.0
const ROAD_HALF_WIDTH := 4.0
const GRAVITY := 9.8
const COAST_DECELERATION_KMH_PER_S := 8.0
const ACCELERATION_KMH_PER_S := 25.0
const BRAKE_KMH_PER_S := 45.0
const TOP_SPEED_KMH := 110.0
const APPROACH_WORLD := 120.0
const STATION_STOP_S := -4.0
const STEER_LATERAL_SPEED := 4.0
const CURVE_DRIFT := 0.6
const CHASE_OFFSET := Vector3(0.0, 2.6, 6.6)
const COCKPIT_OFFSET := Vector3(0.0, 1.9, 0.6)
const LOOK_AHEAD := Vector3(0.0, 1.2, -8.0)
const JOURNAL_LINES := 6
const BOARD_INTERVAL := 1.0
const DEFAULT_MONTH := 12
const GROUND_COLOR := Color(0.42, 0.72, 0.34)
const TIME_SCALE := 180.0
const MADAGASCAR_LATITUDE := -18.9
const MADAGASCAR_LONGITUDE := 47.5
const MADAGASCAR_UTC := 3.0
var _sky_minute := -1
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
var _weather_fx: WeatherFx
var _steering_hud: SteeringWheelHud
var _view := 0
var _horn: AudioStreamPlayer
const VIEW_NAMES := ["Poursuite", "Cockpit", "Côté gauche", "Côté droit", "Drone"]
const VIEW_OFFSETS := [Vector3(0.0, 2.6, 6.6), Vector3(0.0, 1.9, 0.6), Vector3(-3.4, 1.8, 2.0), Vector3(3.4, 1.8, 2.0), Vector3(0.0, 16.0, 8.0)]
var _speed_kmh := 0.0
var _lateral := 0.0
var _approach_s := -APPROACH_WORLD
var _approach_done := false
var _queue: Array = []
var _boarding_timer := 0.0
var _yaw := 0.0
var _path: RoadPath
var _traffic: Traffic
var _crowd: ArrivalCrowd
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
var _gauge: SpeedGauge
var _menu_layer: Control
var _fuel_bar: ProgressBar
var _health_bar: ProgressBar
var _toast: PanelContainer
var _toast_time := 0.0
var _settings: GameSettings
var _settings_panel: SettingsPanel
var _radio_panel: RadioPanel
var _steer_buttons: Array = []
var _belt_menu: Button
var _history: PanelContainer
var _history_label: Label
var _history_lines: Array = []
var _history_time := 0.0
var _last_weather_id := ""


func _ready() -> void:
	_rng.randomize()
	_settings = GameSettings.new()
	_settings.load_file()
	var vehicle: Dictionary = GameData.vehicles()[0]
	_vehicle_speed_factor = float(vehicle["speed"])
	_sim = TaxiSimulation.new(GameData.circuits(), vehicle, _rng, GameData.road_traffic(), GameData.GAUGE_MAX, DEFAULT_MONTH)
	_sim.log_message.connect(_on_log_message)
	_sim.game_over.connect(_on_game_over)
	_sim.journey_completed.connect(_on_journey_completed)
	_total_km = _compute_total_km()
	_build_environment()
	_world = Node3D.new()
	add_child(_world)
	_build_world()
	_build_bus()
	_build_camera()
	_build_hud()
	_refresh_stations()
	_apply_selection()
	_apply_driving_mode()
	_sync_visuals()


func _apply_selection() -> void:
	_vehicle_picker.select(TripSelection.vehicle_index)
	_on_vehicle_selected(TripSelection.vehicle_index)
	_circuit_picker.select(TripSelection.circuit_index)
	_on_circuit_selected(TripSelection.circuit_index)
	_departure_picker.select(TripSelection.hour_index)
	_on_departure_selected(TripSelection.hour_index)


func _physics_process(delta: float) -> void:
	if not _approach_done:
		_approach_step(delta)
		return
	var can_drive := _sim.can_drive()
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

	var pace := _speed_kmh / TOP_SPEED_KMH
	var bend := clampf(_path.curvature(_travelled()) * RoadPath.MIN_RADIUS, -1.0, 1.0)
	_lateral += (steer_input - bend * CURVE_DRIFT) * STEER_LATERAL_SPEED * pace * delta
	_lateral = clampf(_lateral, -ROAD_HALF_WIDTH, ROAD_HALF_WIDTH)
	_yaw = -steer_input * 0.15 * clampf(_speed_kmh / 40.0, 0.0, 1.0)
	_interior.update_steering(steer_input)
	_steering_hud.set_steer(steer_input)
	_sync_visuals()


func _process(delta: float) -> void:
	_history_time -= delta
	_history.visible = _history_time > 0.0
	_update_boarding(delta)
	_toast_time -= delta
	_toast.visible = _toast_time > 0.0
	var cockpit := _view == 1
	var offset: Vector3 = _interior.eye_position() if cockpit else VIEW_OFFSETS[_view]
	var target := offset + _interior.look_offset() if cockpit else LOOK_AHEAD
	_camera.global_position = _bus.global_transform * offset
	_camera.look_at(_bus.global_transform * target, Vector3.UP)
	_camera.near = 0.05
	for part in _bus.get_children():
		if part is Node3D and part != _interior and not part is CollisionShape3D:
			(part as Node3D).visible = not cockpit
	_weather_fx.follow(_bus.global_position)
	_steering_hud.visible = _view != 1 and _settings.driving_mode == GameSettings.MODE_WHEEL
	_interior.visible = _view == 1
	_crowd.update(delta, _travelled(), _lateral, _speed_kmh)


func _compute_total_km() -> float:
	var cities: Array = _sim.cities()
	return float(cities[cities.size() - 1]["km"])


func _build_environment() -> void:
	_sky = Sky3D.new()
	_sky.game_time_enabled = false
	_sky.fog_enabled = false
	add_child(_sky)
	if _sky.tod != null:
		_sky.tod.latitude = deg_to_rad(MADAGASCAR_LATITUDE)
		_sky.tod.longitude = deg_to_rad(MADAGASCAR_LONGITUDE)
		_sky.tod.utc = MADAGASCAR_UTC
	_environment = _sky.environment
	_environment.tonemap_exposure = 0.85
	_sky.sky_contribution = 0.55
	_sky.ambient_energy = 0.8
	_sky.night_ambient_boost = false
	_weather_fx = WeatherFx.new()
	add_child(_weather_fx)
	_weather_fx.setup(_environment)


func _build_world() -> void:
	var cities: Array = _sim.cities()
	_path = RoadPath.create(_sim.active_circuit_id(), cities, KM_TO_WORLD)
	var area := _path.bounds().grow(260.0)
	var centre := area.get_center()
	_add_solid_box(Vector3(area.size.x, 1.0, area.size.y), Vector3(centre.x, -0.5, centre.y), GROUND_COLOR)

	var urban_stops: Array = []
	var urban_names: Array = []
	var last_index := cities.size() - 1
	for index in range(cities.size()):
		var city: Dictionary = cities[index]
		var z := -float(city["km"]) * KM_TO_WORLD
		var important := index == 0 or index == last_index or bool(city["overnight"])
		var region_name := String(city["region"])
		var urban := important or String(Regions.by_name(region_name).get("chef_lieu", "")) == String(city["name"])
		if urban:
			var builder := CityBuilder.new()
			_world.add_child(builder)
			builder.build_city(String(city["name"]), z, important)
			if index == 0:
				_station_sign = builder.build_station_sign(z + 2.0, _selected_station_name())
			_path.bend(builder)
			MeshBaker.bake(builder)
			urban_stops.append(-z)
			urban_names.append(String(city["name"]))
		else:
			_build_village(region_name, z, String(city["name"]), 6)
		if index < last_index:
			var next_z := -float(cities[index + 1]["km"]) * KM_TO_WORLD
			if z - next_z > 150.0:
				_build_village(region_name, (z + next_z) * 0.5, "%s hameau" % String(city["name"]), 3)
		var label := Label3D.new()
		label.text = "%s · %s" % [String(city["name"]), region_name]
		label.pixel_size = 0.02
		label.font_size = 48
		label.outline_size = 12
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.transform = _path.pose(-z, ROAD_HALF_WIDTH + 6.0, 9.0)
		_world.add_child(label)

	var roadside := RoadsideBuilder.new()
	_world.add_child(roadside)
	roadside.build(_sim.active_circuit_id(), cities, _path, urban_names, KM_TO_WORLD, DEFAULT_MONTH)

	_crowd = ArrivalCrowd.new()
	_world.add_child(_crowd)
	_crowd.build(_path, cities, KM_TO_WORLD)

	var road := RoadBuilder.new()
	_world.add_child(road)
	road.build(_path, urban_stops, cities, KM_TO_WORLD)

	var scenery := RoadScenery.new()
	_world.add_child(scenery)
	scenery.build(_path, GROUND_COLOR)

	_traffic = Traffic.new()
	_world.add_child(_traffic)
	_traffic.build(_path)
	_traffic.player_hit.connect(_on_player_hit)
	for city in cities:
		if (RoadsideBuilder.data()["towns"].get(String(city["name"]), {}).get("extras", []) as Array).has("pousse"):
			_traffic.add_pousse(float(city["km"]) * KM_TO_WORLD)


func _build_village(region_name: String, z: float, seed_text: String, houses_per_side: int) -> void:
	var village := VillageBuilder.new()
	_world.add_child(village)
	village.build(region_name, z, seed_text, houses_per_side)
	_path.bend(village)
	MeshBaker.bake(village)


func _clear_world() -> void:
	for child in _world.get_children():
		child.queue_free()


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
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY, 0.0, Color(1, 1, 1, 0.35)))
	return panel


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.theme()
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_build_hud_status(root)
	_build_hud_controls(root)
	_build_menu(root)
	_trip_panel = _card()
	_trip_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_trip_panel.offset_top = 90.0
	_trip_panel.offset_left = -200.0
	_trip_panel.offset_right = 200.0
	_trip_panel.visible = false
	root.add_child(_trip_panel)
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

	_horn = AudioStreamPlayer.new()
	_horn.stream = _make_horn_stream()
	add_child(_horn)

	_booking_panel = _card()
	UiKit.place(_booking_panel, root, Control.PRESET_CENTER_TOP, Rect2(-200, 90, 400, 0))
	_booking_panel.visible = false
	_booking = BookingPanel.new()
	_booking.setup(_sim)
	_booking.booking_done.connect(_on_booking_done)
	_booking_panel.add_child(_booking)

	_map_layer = Control.new()
	root.add_child(_map_layer)
	_map_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_layer.visible = false
	_map = RouteMap.new()
	_map_layer.add_child(_map)
	_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var close_map := UiKit.button("≪", UiKit.RED, Vector2.ZERO, 30)
	close_map.pressed.connect(_toggle_map)
	UiKit.place(close_map, _map_layer, Control.PRESET_TOP_LEFT, Rect2(24, 20, 100, 56))


func _build_hud_status(root: Control) -> void:
	var route := UiKit.label("", 18, UiKit.YELLOW)
	route.add_theme_stylebox_override("normal", UiKit.box(Color("0f6b3a"), 0.0))
	route.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(route, root, Control.PRESET_CENTER_TOP, Rect2(-250, 12, 500, 0))
	_labels["stop"] = route

	var gauges := _card()
	UiKit.place(gauges, root, Control.PRESET_TOP_RIGHT, Rect2(-312, 12, 220, 0))
	var bars := VBoxContainer.new()
	gauges.add_child(bars)
	_fuel_bar = _hud_bar(bars, "ESSENCE", UiKit.GREEN)
	_health_bar = _hud_bar(bars, "ÉTAT", UiKit.BLUE)

	var menu_button := UiKit.button("MENU", UiKit.BLUE, Vector2(120.0, 52.0), 20)
	menu_button.pressed.connect(func() -> void: _menu_layer.visible = true)
	UiKit.place(menu_button, root, Control.PRESET_TOP_RIGHT, Rect2(-132, 74, 120, 52))

	_history = _card()
	_history.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_history.visible = false
	UiKit.place(_history, root, Control.PRESET_TOP_LEFT, Rect2(20, 110, 340, 0))
	_history_label = UiKit.label("", 15)
	_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_history_label.custom_minimum_size = Vector2(316, 0)
	_history.add_child(_history_label)

	_toast = _card()
	_toast.add_theme_stylebox_override("panel", UiKit.box(Color(0.23, 0.08, 0.42, 0.88), 0.1, UiKit.PURPLE))
	UiKit.place(_toast, root, Control.PRESET_TOP_LEFT, Rect2(20, 14, 340, 0))
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	_journal = UiKit.label("", 15)
	_journal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_journal.custom_minimum_size = Vector2(316, 0)
	_toast.add_child(_journal)


func _hud_bar(parent: Control, caption: String, color: Color) -> ProgressBar:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var title := UiKit.label(caption, 13)
	title.custom_minimum_size = Vector2(68, 0)
	row.add_child(title)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", UiKit.box(Color(1, 1, 1, 0.15), 0.4, Color.TRANSPARENT, 0))
	bar.add_theme_stylebox_override("fill", UiKit.box(color, 0.4, Color.TRANSPARENT, 0))
	row.add_child(bar)
	return bar


func _round_action(root: Control, id: String, preset: Control.LayoutPreset, rect: Rect2, action: Callable) -> UiRoundButton:
	var button := UiRoundButton.create(id, rect.size.x)
	button.pressed.connect(action)
	UiKit.place(button, root, preset, rect)
	return button


func _build_hud_controls(root: Control) -> void:
	_steering_hud = SteeringWheelHud.new()
	_steering_hud.visible = false
	root.add_child(_steering_hud)

	_steering_hud.steer_dragged.connect(func(value: float) -> void: _steer = value if _settings.driving_mode == GameSettings.MODE_WHEEL else _steer)

	for side in [-1, 1]:
		var steer := UiRoundButton.create("left" if side < 0 else "right", 132.0)
		steer.button_down.connect(func() -> void: _steer = float(side))
		steer.button_up.connect(func() -> void: _steer = 0.0)
		UiKit.place(steer, root, Control.PRESET_BOTTOM_LEFT, Rect2(24 if side < 0 else 180, -160, 132, 132))
		_steer_buttons.append(steer)

	_gauge = SpeedGauge.new()
	_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(_gauge, root, Control.PRESET_CENTER_BOTTOM, Rect2(-170, -110, 340, 100))

	var drive := PedalButton.create("CONDUIRE", Vector2.ZERO)
	drive.button_down.connect(func() -> void: _throttle = true)
	drive.button_up.connect(func() -> void: _throttle = false)
	UiKit.place(drive, root, Control.PRESET_BOTTOM_RIGHT, Rect2(-138, -250, 114, 230))
	var brake := PedalButton.create("FREIN", Vector2.ZERO)
	brake.button_down.connect(func() -> void: _brake = true)
	brake.button_up.connect(func() -> void: _brake = false)
	UiKit.place(brake, root, Control.PRESET_BOTTOM_RIGHT, Rect2(-292, -156, 140, 136))
	var clutch := PedalButton.create("EMBRAYAGE", Vector2.ZERO)
	clutch.button_down.connect(func() -> void: _gearbox.set_clutch(true))
	clutch.button_up.connect(func() -> void: _gearbox.set_clutch(false))
	UiKit.place(clutch, root, Control.PRESET_BOTTOM_RIGHT, Rect2(-426, -136, 120, 116))

	var gear_panel := _card()
	UiKit.place(gear_panel, root, Control.PRESET_BOTTOM_RIGHT, Rect2(-106, -486, 82, 0))
	var gear_lever := VBoxContainer.new()
	gear_panel.add_child(gear_lever)
	_add_gear_button(gear_lever, "V+", func() -> void: _on_shift_pressed(true))
	_add_gear_button(gear_lever, "R", _on_reverse_pressed)
	_add_gear_button(gear_lever, "V-", func() -> void: _on_shift_pressed(false))


func _build_menu(root: Control) -> void:
	_menu_layer = ColorRect.new()
	(_menu_layer as ColorRect).color = Color(0.02, 0.03, 0.07, 0.9)
	_menu_layer.visible = false
	_menu_layer.z_index = 1
	root.add_child(_menu_layer)
	_menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := UiKit.label("MENU", 34, Color.WHITE, 900)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_stylebox_override("normal", UiKit.box(UiKit.PURPLE, 0.0))
	UiKit.place(title, _menu_layer, Control.PRESET_TOP_WIDE, Rect2(0, 20, 0, 60))
	var back := UiKit.button("≪", UiKit.RED, Vector2.ZERO, 30)
	back.pressed.connect(func() -> void: _menu_layer.visible = false)
	UiKit.place(back, _menu_layer, Control.PRESET_TOP_LEFT, Rect2(24, 22, 100, 56))

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	UiKit.place(grid, _menu_layer, Control.PRESET_TOP_LEFT, Rect2(40, 120, 680, 0))
	_add_grid_button(grid, "Trajet", func() -> void: _trip_panel.visible = not _trip_panel.visible)
	_add_grid_button(grid, "Paramètres", func() -> void: _settings_panel.visible = true)
	_add_grid_button(grid, "Carte", _toggle_map)
	_add_grid_button(grid, "Réserver", func() -> void: _booking_panel.visible = not _booking_panel.visible)
	_add_grid_button(grid, "Départ", _on_depart_pressed)
	_add_grid_button(grid, "Garage", func() -> void: get_tree().change_scene_to_file("res://scenes/garage.tscn"))
	_add_grid_button(grid, "Porte", _on_arrive_pressed)
	_add_grid_button(grid, "Plein", _on_refuel_pressed)
	_add_grid_button(grid, "Réparer", _on_repair_pressed)
	_add_grid_button(grid, "Chauffeur", _on_driver_pressed)
	_add_grid_button(grid, "Repas 1 h", _on_meal_pressed)
	_add_grid_button(grid, "Pause 15 min", _on_pause_pressed)
	_add_grid_button(grid, "Vue", _on_view_pressed)
	_add_grid_button(grid, "Klaxon", _on_horn_pressed)
	_belt_menu = _add_grid_button(grid, "Ceinture", func() -> void: _sim.toggle_belt())

	_radio_panel = RadioPanel.new()
	_radio_panel.setup(_settings)
	_radio_panel.set_music_volume(_settings.music_volume)
	_settings_panel = SettingsPanel.new()
	_settings_panel.setup(_settings, _radio_panel)
	_settings_panel.visible = false
	UiKit.place(_settings_panel, root, Control.PRESET_CENTER_LEFT, Rect2(60, -260, 360, 520))
	_settings_panel.driving_mode_changed.connect(func(_mode: String) -> void: _apply_driving_mode())

	var details := _card()
	UiKit.place(details, _menu_layer, Control.PRESET_TOP_RIGHT, Rect2(-520, 110, 480, 0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	details.add_child(box)
	for key in ["weather", "money", "fuel", "health", "speed", "passengers", "month", "driver", "station", "gare", "belt", "gear", "parts"]:
		var label := UiKit.label("", 15)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
		_labels[key] = label


func _add_grid_button(parent: Control, text: String, action: Callable) -> Button:
	var button := UiKit.button(text.to_upper(), Color("173b63"), Vector2(211, 56), 17)
	button.pressed.connect(func() -> void:
		_menu_layer.visible = false
		action.call())
	parent.add_child(button)
	return button


func _apply_driving_mode() -> void:
	var wheel := _settings.driving_mode == GameSettings.MODE_WHEEL
	_steering_hud.visible = wheel and _view != 1
	for button in _steer_buttons:
		(button as Control).visible = not wheel


func _add_history(line: String) -> void:
	_history_lines.append(line)
	while _history_lines.size() > 6:
		_history_lines.pop_front()
	_history_label.text = "Historique\n" + "\n".join(PackedStringArray(_history_lines))
	_history_time = 10.0
	_history.visible = true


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
	_lateral = 0.0
	_yaw = 0.0
	_approach_s = -APPROACH_WORLD
	_approach_done = false
	_speed_kmh = 0.0
	_refresh_queue()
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


func _add_gear_button(parent: Control, text: String, action: Callable) -> void:
	var button := UiKit.button(text, Color("2b2f38"), Vector2(60.0, 50.0), 20, 0.0)
	button.pressed.connect(action)
	parent.add_child(button)


func _approach_step(delta: float) -> void:
	var gas := (Input.is_action_pressed("ui_up") or _throttle) and not _gearbox.clutch_down()
	var brake := Input.is_action_pressed("ui_down") or _brake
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
	var pace := _speed_kmh / TOP_SPEED_KMH
	var bend := clampf(_path.curvature(_travelled()) * RoadPath.MIN_RADIUS, -1.0, 1.0)
	_lateral = clampf(_lateral + (steer_input - bend * CURVE_DRIFT) * STEER_LATERAL_SPEED * pace * delta, -ROAD_HALF_WIDTH, ROAD_HALF_WIDTH)
	_yaw = -steer_input * 0.15 * clampf(_speed_kmh / 40.0, 0.0, 1.0)
	_approach_s += _speed_kmh * delta * TIME_SCALE / 3600.0 * KM_TO_WORLD
	if _approach_s >= STATION_STOP_S:
		_approach_s = STATION_STOP_S
		_approach_done = true
		_speed_kmh = 0.0
		_lateral = 0.0
		_yaw = 0.0
		_sim.log_message.emit("Arrivée à la gare : les passagers peuvent monter.")
		_refresh_queue()
	_interior.update_steering(steer_input)
	_steering_hud.set_steer(steer_input)
	_sync_visuals()


func _queue_position(index: int) -> Vector3:
	return _path.point(-3.0 + float(index) * 1.2, 7.0, 0.0)


func _refresh_queue() -> void:
	for body in _queue:
		body.queue_free()
	_queue.clear()
	if not _approach_done or _sim.has_departed():
		return
	for index in range(_sim.waiting_to_board()):
		var body := People.spawn(self, index % People.AVATARS.size(), "stand")
		body.position = _queue_position(index)
		_queue.append(body)


func _update_boarding(delta: float) -> void:
	if not _approach_done or _sim.has_departed() or _sim.waiting_to_board() == 0:
		return
	_boarding_timer -= delta
	if _boarding_timer > 0.0:
		return
	_boarding_timer = BOARD_INTERVAL
	if _queue.is_empty() or not _sim.board_next():
		return
	var boarded: Dictionary = _sim.reservations()[_sim.boarded_count() - 1]
	_add_history("Monte : %s" % String(boarded["name"]))
	var body: MeshInstance3D = _queue.pop_front()
	for index in range(_queue.size()):
		_queue[index].position = _queue_position(index)
	var door := _path.point(_travelled() - 1.2, 1.25, 0.9)
	var tween := create_tween()
	tween.tween_property(body, "position", door, 1.2)
	tween.tween_callback(body.queue_free)


func _on_depart_pressed() -> void:
	if not _approach_done:
		_sim.log_message.emit("Conduis le bus jusqu'à la gare avant de partir.")
		return
	if _speed_kmh > 0.0:
		_sim.log_message.emit("Arrête le bus avant le départ.")
		return
	if _sim.depart_from_station():
		_refresh_queue()


func _on_booking_done(message: String) -> void:
	if message.begins_with("Réservation confirmée"):
		_booking_panel.visible = false


func _on_arrive_pressed() -> void:
	var leaving: Array = []
	for person in _sim.reservations():
		if int(person["dest"]) == _sim.current_step() + 1:
			leaving.append(String(person["name"]))
	if _sim.arrive():
		_speed_kmh = 0.0
		_booking.refresh()
		var town := String(_sim.cities()[_sim.current_step()]["name"])
		for name in leaving:
			_add_history("Descend à %s : %s" % [town, name])


func _on_departure_selected(index: int) -> void:
	var hour: float = [7.0, 9.0, 11.0, 13.0, 15.0, 17.0][index]
	if not _sim.set_start_hour(hour):
		_departure_picker.select(_departure_index_of(_sim.start_hour()))
		return
	_set_sky_time(_sim.clock_hour())


func _set_sky_time(hour: float) -> void:
	var minute := int(floor(hour * 60.0))
	if minute == _sky_minute:
		return
	_sky_minute = minute
	_sky.current_time = hour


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
		_map.set_data(Regions.all(), circuit_regions, String(_sim.cities()[_sim.current_step()]["region"]), _sim.active_circuit_id())


func _apply_weather_visuals() -> void:
	var weather_id := String(_sim.current_weather()["id"])
	if weather_id != _last_weather_id:
		_last_weather_id = weather_id
		_weather_fx.apply(weather_id)


func _travelled() -> float:
	return _approach_s + _sim.progress_fraction() * _total_km * KM_TO_WORLD


func _on_player_hit() -> void:
	_speed_kmh = 0.0
	_sim.collide()


func _sync_visuals() -> void:
	if is_instance_valid(_traffic):
		_traffic.set_player(_travelled(), _lateral, _speed_kmh * TIME_SCALE / 3600.0 * KM_TO_WORLD, _sim.has_departed())
	_bus.transform = _path.pose(_travelled(), _lateral, 0.06, _yaw)
	_set_sky_time(_sim.clock_hour())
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
	_gauge.set_values(_speed_kmh, _gearbox.max_speed_kmh(_vehicle_speed_factor))
	_fuel_bar.value = _sim.fuel()
	_health_bar.value = _sim.health()
	var belt_color := UiKit.GREEN if _sim.belt_fastened() else UiKit.RED
	_belt_menu.modulate = belt_color
	_labels["passengers"].text = "Passagers : %d / %d" % [_sim.reservations().size(), _sim.capacity()]
	_labels["gare"].text = "En route · %d à bord" % _sim.boarded_count() if _sim.has_departed() else "Gare : %d à monter · %d à bord" % [_sim.waiting_to_board(), _sim.boarded_count()]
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
	_log_lines.append(message)
	while _log_lines.size() > JOURNAL_LINES:
		_log_lines.pop_front()
	_journal.text = "\n".join(PackedStringArray(_log_lines.slice(-2)))
	_toast_time = 5.0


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
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
