extends Control

const GARAGE_SCENE := "res://scenes/garage.tscn"
const MINIMUM_SECONDS := 2.5

var _elapsed := 0.0
var _shown := 0.0
var _bar: ProgressBar
var _status: Label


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
	ResourceLoader.load_threaded_request(GARAGE_SCENE)


func _process(delta: float) -> void:
	_elapsed += delta
	var progress: Array = []
	var state := ResourceLoader.load_threaded_get_status(GARAGE_SCENE, progress)
	var loaded := 1.0 if state == ResourceLoader.THREAD_LOAD_LOADED else float(progress[0] if not progress.is_empty() else 0.0)
	_shown = minf(loaded, _elapsed / MINIMUM_SECONDS)
	_bar.value = _shown * 100.0
	_status.text = "Chargement…  %d %%" % int(_shown * 100.0)
	if state == ResourceLoader.THREAD_LOAD_LOADED and _shown >= 1.0:
		set_process(false)
		get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(GARAGE_SCENE))
