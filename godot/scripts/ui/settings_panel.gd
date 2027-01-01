class_name SettingsPanel
extends PanelContainer

signal driving_mode_changed(mode: String)
signal volumes_changed(sfx: float, music: float)

var _settings: GameSettings
var _mode: OptionButton
var _sfx: HSlider
var _music: HSlider


func setup(settings: GameSettings, radio: RadioPanel) -> void:
	_settings = settings
	custom_minimum_size = Vector2(360.0, 0.0)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360.0, 500.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size = Vector2(340.0, 0.0)
	scroll.add_child(box)
	var title := Label.new()
	title.text = "PARAMÈTRES"
	title.add_theme_font_size_override("font_size", 18)
	box.add_child(title)

	box.add_child(_caption("Mode de conduite"))
	_mode = OptionButton.new()
	_mode.add_item("Boutons directionnels")
	_mode.add_item("Volant")
	_mode.select(1 if _settings.driving_mode == GameSettings.MODE_WHEEL else 0)
	_mode.item_selected.connect(_on_mode_selected)
	box.add_child(_mode)

	box.add_child(_caption("Effets sonores"))
	_sfx = _make_slider(_settings.sfx_volume)
	box.add_child(_sfx)
	box.add_child(_caption("Musique"))
	_music = _make_slider(_settings.music_volume)
	box.add_child(_music)
	_sfx.value_changed.connect(func(_value: float) -> void: _on_volume_changed())
	_music.value_changed.connect(func(_value: float) -> void: _on_volume_changed())

	var radio_button := Button.new()
	radio_button.text = "Radio"
	radio_button.custom_minimum_size = Vector2(0.0, 44.0)
	radio_button.pressed.connect(func() -> void: radio.visible = not radio.visible)
	box.add_child(radio_button)
	box.add_child(radio)

	var close := Button.new()
	close.text = "Fermer"
	close.custom_minimum_size = Vector2(0.0, 44.0)
	close.pressed.connect(func() -> void: visible = false)
	box.add_child(close)


func _caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 14)
	return label


func _make_slider(value: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(0.0, 28.0)
	return slider


func _on_mode_selected(index: int) -> void:
	var mode := GameSettings.MODE_WHEEL if index == 1 else GameSettings.MODE_BUTTONS
	_settings.set_driving_mode(mode)
	_settings.save_file()
	driving_mode_changed.emit(mode)


func _on_volume_changed() -> void:
	_settings.set_sfx_volume(_sfx.value)
	_settings.set_music_volume(_music.value)
	_settings.save_file()
	volumes_changed.emit(_settings.sfx_volume, _settings.music_volume)
