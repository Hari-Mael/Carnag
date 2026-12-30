extends Control

const GAME_SCENE := "res://scenes/main.tscn"

var _world: GarageWorld
var _page: Control
var _preview_index := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiKit.theme()
	_world = GarageWorld.new()
	add_child(_world)
	_show_home()


func _new_page() -> void:
	if _page != null:
		_page.queue_free()
	_page = Control.new()
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_page)
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _add(node: Control, preset: Control.LayoutPreset, rect: Rect2) -> Control:
	return UiKit.place(node, _page, preset, rect)


func _add_button(text: String, color: Color, preset: Control.LayoutPreset, rect: Rect2, action: Callable, font_size: int = 22) -> Button:
	var button := UiKit.button(text, color, Vector2.ZERO, font_size)
	button.pressed.connect(action)
	_add(button, preset, rect)
	return button


func _show_home() -> void:
	_new_page()
	_preview_index = TripSelection.vehicle_index
	_world.show_vehicle(String(GameData.vehicles()[_preview_index]["id"]))
	_add_button("⏻", UiKit.RED, Control.PRESET_TOP_LEFT, Rect2(24, 20, 90, 60), func() -> void: get_tree().quit(), 30)
	_add_button("PARAMÈTRES", UiKit.RED, Control.PRESET_TOP_LEFT, Rect2(20, 104, 230, 54), func() -> void: pass)
	var money := UiKit.label("1 000 000 Ar" if GameData.STARTING_ARIARY == 1000000 else "%d Ar" % GameData.STARTING_ARIARY, 24, UiKit.YELLOW)
	money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money.add_theme_stylebox_override("normal", UiKit.box(UiKit.NAVY, 0.25))
	_add(money, Control.PRESET_TOP_RIGHT, Rect2(-260, 20, 232, 48))
	_add_button("GARAGE", UiKit.PURPLE, Control.PRESET_BOTTOM_LEFT, Rect2(30, -110, 250, 82), _show_vehicles, 28)
	_add_button("JOUER  ≫", UiKit.GREEN, Control.PRESET_BOTTOM_RIGHT, Rect2(-310, -114, 280, 86), _show_circuits, 36)


func _show_vehicles() -> void:
	_new_page()
	var vehicle: Dictionary = GameData.vehicles()[_preview_index]
	_world.show_vehicle(String(vehicle["id"]))
	_add_button("≪", UiKit.RED, Control.PRESET_TOP_LEFT, Rect2(24, 20, 100, 56), _show_home, 30)
	for side in [-1, 1]:
		var arrow := _add_button("≪" if side < 0 else "≫", Color(0.2, 0.75, 0.15, 0.9), Control.PRESET_CENTER_LEFT if side < 0 else Control.PRESET_CENTER_RIGHT,
			Rect2(40 if side < 0 else -150, -45, 110, 90), _cycle_vehicle.bind(side), 52)
		arrow.name = "Arrow%d" % side

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(UiKit.NAVY, 0.0, UiKit.PURPLE))
	_add(panel, Control.PRESET_BOTTOM_LEFT, Rect2(24, -262, 470, 238))
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	panel.add_child(rows)
	var title := UiKit.label("CARACTÉRISTIQUES", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	rows.add_child(_stat("Vitesse", float(vehicle["speed"]) / 1.05, "×%.2f" % float(vehicle["speed"]), UiKit.YELLOW))
	rows.add_child(_stat("Places", float(vehicle["capacity"]) / 18.0, str(int(vehicle["capacity"])), UiKit.BLUE))
	rows.add_child(_stat("Consommation", float(vehicle["fuel"]) / 1.2, "×%.2f" % float(vehicle["fuel"]), UiKit.RED))

	var vehicle_name := UiKit.label(String(vehicle["name"]).to_upper(), 34, Color.WHITE, 900)
	vehicle_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add(vehicle_name, Control.PRESET_CENTER_TOP, Rect2(-300, 24, 600, 48))
	_add_button("SÉLECTIONNER", UiKit.BLUE, Control.PRESET_BOTTOM_RIGHT, Rect2(-300, -100, 270, 72), _select_vehicle, 28)


func _stat(caption: String, ratio: float, value: String, color: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(UiKit.label("%s   %s" % [caption.to_upper(), value], 16))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.value = clampf(ratio, 0.0, 1.0) * 100.0
	bar.custom_minimum_size = Vector2(0, 14)
	bar.add_theme_stylebox_override("background", UiKit.box(Color(1, 1, 1, 0.14), 0.4, Color.TRANSPARENT, 0))
	bar.add_theme_stylebox_override("fill", UiKit.box(color, 0.4, Color.TRANSPARENT, 0))
	box.add_child(bar)
	return box


func _cycle_vehicle(step: int) -> void:
	_preview_index = posmod(_preview_index + step, GameData.vehicles().size())
	_show_vehicles()


func _select_vehicle() -> void:
	TripSelection.vehicle_index = _preview_index
	_show_home()


func _cards_page(title_text: String, color: Color, back: Callable) -> HBoxContainer:
	_new_page()
	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.03, 0.07, 0.88)
	_page.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var band := Panel.new()
	band.add_theme_stylebox_override("panel", UiKit.box(color.darkened(0.45), 0.0, color))
	_add(band, Control.PRESET_HCENTER_WIDE, Rect2(0, -260, 0, 520))
	var title := UiKit.label(title_text, 34, Color.WHITE, 900)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_stylebox_override("normal", UiKit.box(color, 0.0))
	_add(title, Control.PRESET_HCENTER_WIDE, Rect2(0, -260, 0, 68))
	_add_button("≪", UiKit.RED, Control.PRESET_TOP_LEFT, Rect2(24, 20, 100, 56), back, 30)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_add(scroll, Control.PRESET_HCENTER_WIDE, Rect2(30, -168, -30, 410))
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	scroll.add_child(row)
	return row


func _card(number: String, caption: String, detail: String, scenery: SceneryCard, color: Color, width: float, action: Callable) -> Control:
	var card := Button.new()
	card.custom_minimum_size = Vector2(width, 390)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		card.add_theme_stylebox_override(state, UiKit.box(color if state != "normal" else color.darkened(0.3), 0.0, Color.WHITE if state != "normal" else color.lightened(0.35), 4))
	card.pressed.connect(action)
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(scenery, card, Control.PRESET_TOP_LEFT, Rect2(8, 8, width - 16, 272))
	var badge := UiKit.label(number, 26, Color.WHITE, 900)
	badge.add_theme_stylebox_override("normal", UiKit.box(color, 0.25))
	UiKit.place(badge, card, Control.PRESET_TOP_LEFT, Rect2(8, 8, 56, 40))
	var footer := UiKit.label(caption, 21, Color("10182a"), 900)
	footer.add_theme_constant_override("outline_size", 0)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_theme_stylebox_override("normal", UiKit.box(Color.WHITE, 0.0))
	UiKit.place(footer, card, Control.PRESET_TOP_LEFT, Rect2(8, 288, width - 16, 52))
	var note := UiKit.label(detail, 16)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(note, card, Control.PRESET_TOP_LEFT, Rect2(8, 350, width - 16, 30))
	return card


func _show_circuits() -> void:
	var row := _cards_page("CIRCUITS", UiKit.PURPLE, _show_home)
	var circuits: Array = GameData.circuits()
	for index in range(circuits.size()):
		var cities: Array = circuits[index]["cities"]
		var scenery := SceneryCard.new()
		scenery.variant = index
		scenery.vehicle = load("res://images/cards/%s.png" % String(GameData.vehicles()[TripSelection.vehicle_index]["id"]))
		scenery.ground = [Color("a8763e"), Color("3f8f4a"), Color("9a9a3c"), Color("b25d36")][index % 4]
		var title := String(circuits[index]["name"]).get_slice(" (", 0)
		var destination := String(cities[cities.size() - 1]["name"]).get_slice(" (", 0)
		row.add_child(_card(str(index + 1), "%s · %s" % [title, destination], "%d km" % int(cities[cities.size() - 1]["km"]),
			scenery, UiKit.PURPLE, 276, _pick_circuit.bind(index)))


func _pick_circuit(index: int) -> void:
	TripSelection.circuit_index = index
	_show_hours()


func _show_hours() -> void:
	var row := _cards_page("À QUELLE HEURE PARTIR ?", UiKit.BLUE, _show_circuits)
	for index in range(TripSelection.HOURS.size()):
		var hour: int = TripSelection.HOURS[index]
		var scenery := SceneryCard.new()
		var evening := clampf((hour - 11) / 6.0, 0.0, 1.0)
		scenery.sky_top = Color("3f8fdc").lerp(Color("4b2a6b"), evening)
		scenery.sky_bottom = Color("d8efff").lerp(Color("ff8a3d"), evening)
		scenery.sun_height = absf(hour - 12) / 7.0
		scenery.variant = 1
		row.add_child(_card(str(index + 1), "%02dh00" % hour, "Matin" if hour < 12 else ("Après-midi" if hour < 16 else "Soir"),
			scenery, UiKit.BLUE, 176, _start.bind(index)))


func _start(index: int) -> void:
	TripSelection.hour_index = index
	get_tree().change_scene_to_file(GAME_SCENE)
