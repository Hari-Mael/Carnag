class_name MiniRadio
extends PanelContainer

var _radio: RadioPanel
var _title: Label
var _volume: HSlider
var _shuffle: Button
var _repeat: Button
var _play: Button


func setup(radio: RadioPanel, volume: float) -> void:
	_radio = radio
	custom_minimum_size = Vector2(320.0, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.1, 0.72)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(10)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	_title = UiKit.label("Aucune chanson", 14)
	_title.clip_text = true
	box.add_child(_title)
	_volume = HSlider.new()
	_volume.min_value = 0.0
	_volume.max_value = 1.0
	_volume.step = 0.05
	_volume.value = volume
	_volume.value_changed.connect(func(value: float) -> void: _radio.set_volume(value))
	box.add_child(_volume)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_shuffle = _small_button("⇄", func() -> void: _radio.set_shuffle(not _radio.is_shuffle()))
	row.add_child(_shuffle)
	row.add_child(UiRoundButton.create("left", 46.0))
	row.get_child(row.get_child_count() - 1).pressed.connect(func() -> void: _radio.previous_song())
	_play = _small_button("▶", func() -> void: _radio.toggle_playback())
	row.add_child(_play)
	row.add_child(UiRoundButton.create("right", 46.0))
	row.get_child(row.get_child_count() - 1).pressed.connect(func() -> void: _radio.next_song())
	_repeat = _small_button("⟲", func() -> void: _radio.set_repeat(not _radio.is_repeat()))
	row.add_child(_repeat)


func _process(_delta: float) -> void:
	if _radio == null:
		return
	_title.text = "♪ " + _radio.current_title()
	_play.text = "❚❚" if _radio.is_playing() else "▶"
	_shuffle.modulate = Color(1.0, 0.8, 0.2) if _radio.is_shuffle() else Color.WHITE
	_repeat.modulate = Color(1.0, 0.8, 0.2) if _radio.is_repeat() else Color.WHITE


func _small_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(46.0, 46.0)
	button.add_theme_font_size_override("font_size", 18)
	button.pressed.connect(action)
	return button
