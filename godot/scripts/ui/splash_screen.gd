extends Control

const GAME_SCENE := "res://scenes/garage.tscn"
const LOADING_SECONDS := 3.5
const ORANGE := Color(1.0, 0.55, 0.1)
const DARK := Color(0.04, 0.05, 0.08, 0.78)

var _elapsed := 0.0
var _warm_ids: Array = []
var _warm_index := 0
var _settings: GameSettings
var _settings_panel: SettingsPanel
var _radio: RadioPanel
var _bar: ProgressBar
var _percent: Label
var _menu: VBoxContainer
var _loading_box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color.BLACK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var picture := TextureRect.new()
	picture.texture = load("res://images/camaro_black.png")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var title := Label.new()
	title.text = "CARNAG"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", ORANGE)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 8)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	title.offset_left = 24.0
	title.offset_top = 20.0
	add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Taxi-brousse · Madagascar"
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	subtitle.add_theme_constant_override("outline_size", 6)
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	subtitle.offset_left = 26.0
	subtitle.offset_top = 92.0
	add_child(subtitle)

	_loading_box = VBoxContainer.new()
	_loading_box.add_theme_constant_override("separation", 8)
	_loading_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_loading_box.offset_left = 80.0
	_loading_box.offset_right = -80.0
	_loading_box.offset_top = -110.0
	_loading_box.offset_bottom = -30.0
	add_child(_loading_box)
	_bar = ProgressBar.new()
	_bar.max_value = 100.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0.0, 18.0)
	_loading_box.add_child(_bar)
	_percent = Label.new()
	_percent.add_theme_font_size_override("font_size", 14)
	_percent.add_theme_color_override("font_outline_color", Color.BLACK)
	_percent.add_theme_constant_override("outline_size", 4)
	_loading_box.add_child(_percent)

	for vehicle in GameData.vehicles():
		_warm_ids.append(String(vehicle["id"]))
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 14)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_menu.offset_left = -300.0
	_menu.offset_right = -40.0
	_menu.offset_top = -150.0
	_menu.offset_bottom = 150.0
	_menu.visible = false
	add_child(_menu)
	_add_menu_button("DÉMARRER", ORANGE, func() -> void: get_tree().change_scene_to_file(GAME_SCENE))
	_add_menu_button("OPTIONS", DARK, func() -> void: _settings_panel.visible = not _settings_panel.visible)
	_add_menu_button("QUITTER", DARK, func() -> void: get_tree().quit())
	_settings = GameSettings.new()
	_settings.load_file()
	_radio = RadioPanel.new()
	_radio.setup(_settings)
	_radio.set_music_volume(_settings.music_volume)
	_radio.visible = false
	_settings_panel = SettingsPanel.new()
	_settings_panel.setup(_settings, _radio)
	_settings_panel.visible = false
	_settings_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_settings_panel)


func _process(delta: float) -> void:
	if _menu.visible:
		return
	_elapsed += delta
	if _warm_index < _warm_ids.size():
		Traffic.car_prototype(String(_warm_ids[_warm_index]))
		_warm_index += 1
	var warm_ratio := float(_warm_index) / maxf(1.0, float(_warm_ids.size()))
	var ratio := minf(clampf(_elapsed / LOADING_SECONDS, 0.0, 1.0), warm_ratio)
	_bar.value = ratio * 100.0
	_percent.text = "Chargement… %d %%" % int(ratio * 100.0)
	if ratio >= 1.0:
		_loading_box.visible = false
		_menu.visible = true


func _add_menu_button(text: String, color: Color, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(260.0, 58.0)
	button.add_theme_font_size_override("font_size", 22)
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(14)
	style.set_content_margin_all(10)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.pressed.connect(action)
	_menu.add_child(button)
