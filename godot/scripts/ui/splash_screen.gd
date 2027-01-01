extends Control

const GARAGE_SCENE := "res://scenes/garage.tscn"
const MINIMUM_SECONDS := 2.5

var _elapsed := 0.0
var _shown := 0.0
var _bar: ProgressBar
var _status: Label
var _menu: VBoxContainer
var _settings: GameSettings
var _settings_panel: SettingsPanel
var _radio: RadioPanel
var _warm_ids: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var picture := TextureRect.new()
	picture.texture = load("res://images/camaro_black.jpg")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.02, 0.16, 0.22, 0.75))
	gradient.set_color(1, Color(0.32, 0.02, 0.04, 0.85))
	var shade_texture := GradientTexture2D.new()
	shade_texture.gradient = gradient
	shade_texture.fill_to = Vector2(0, 1)
	var shade := TextureRect.new()
	shade.texture = shade_texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var logo := UiKit.label("CARNAG", 84, Color.WHITE, 900)
	logo.add_theme_color_override("font_outline_color", UiKit.RED)
	logo.add_theme_constant_override("outline_size", 12)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiKit.place(logo, self, Control.PRESET_BOTTOM_RIGHT, Rect2(-620, -230, 590, 100))
	var subtitle := UiKit.label("TAXI-BROUSSE · MADAGASCAR", 24, UiKit.YELLOW)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UiKit.place(subtitle, self, Control.PRESET_BOTTOM_RIGHT, Rect2(-620, -135, 590, 34))

	_status = UiKit.label("", 18)
	UiKit.place(_status, self, Control.PRESET_BOTTOM_RIGHT, Rect2(-520, -72, 490, 26))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", UiKit.box(Color(0, 0, 0, 0.55), 0.3, Color.TRANSPARENT, 0))
	_bar.add_theme_stylebox_override("fill", UiKit.box(UiKit.BLUE, 0.3, Color.TRANSPARENT, 0))
	UiKit.place(_bar, self, Control.PRESET_BOTTOM_RIGHT, Rect2(-520, -40, 490, 10))

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 14)
	_menu.visible = false
	UiKit.place(_menu, self, Control.PRESET_CENTER_RIGHT, Rect2(-300, -150, 260, 300))
	_add_menu_button("DÉMARRER", UiKit.box(Color(1.0, 0.55, 0.1), 0.25, Color.TRANSPARENT, 0), _on_start_pressed)
	_add_menu_button("OPTIONS", UiKit.box(Color(0.04, 0.05, 0.08, 0.85), 0.25, Color.TRANSPARENT, 0), func() -> void: _settings_panel.visible = not _settings_panel.visible)
	_add_menu_button("QUITTER", UiKit.box(Color(0.04, 0.05, 0.08, 0.85), 0.25, Color.TRANSPARENT, 0), func() -> void: get_tree().quit())

	_settings = GameSettings.new()
	_settings.load_file()
	_radio = RadioPanel.new()
	_radio.setup(_settings)
	_radio.set_music_volume(_settings.music_volume)
	_settings_panel = SettingsPanel.new()
	_settings_panel.setup(_settings, _radio)
	_settings_panel.visible = false
	UiKit.place(_settings_panel, self, Control.PRESET_CENTER_LEFT, Rect2(60, -260, 360, 520))

	for vehicle in GameData.vehicles():
		_warm_ids.append(String(vehicle["id"]))
	ResourceLoader.load_threaded_request(GARAGE_SCENE)


func _process(delta: float) -> void:
	_elapsed += delta
	if not _warm_ids.is_empty():
		Traffic.car_prototype(String(_warm_ids.pop_back()))
	var progress: Array = []
	var state := ResourceLoader.load_threaded_get_status(GARAGE_SCENE, progress)
	var loaded := 1.0 if state == ResourceLoader.THREAD_LOAD_LOADED else float(progress[0] if not progress.is_empty() else 0.0)
	var ready_assets := _warm_ids.is_empty()
	_shown = minf(minf(loaded, _elapsed / MINIMUM_SECONDS), 1.0 if ready_assets else 0.99)
	_bar.value = _shown * 100.0
	_status.text = "Chargement…  %d %%" % int(_shown * 100.0)
	if _shown >= 1.0 and not _menu.visible:
		_menu.visible = true
		_status.text = ""
		_bar.visible = false


func _on_start_pressed() -> void:
	set_process(false)
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(GARAGE_SCENE))


func _add_menu_button(text: String, style: StyleBoxFlat, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(260.0, 60.0)
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.pressed.connect(action)
	_menu.add_child(button)
