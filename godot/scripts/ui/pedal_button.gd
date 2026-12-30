class_name PedalButton
extends Button

var caption := ""


static func create(text_value: String, min_size: Vector2) -> PedalButton:
	var result := PedalButton.new()
	result.caption = text_value
	result.custom_minimum_size = min_size
	result.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		result.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	result.button_down.connect(result.queue_redraw)
	result.button_up.connect(result.queue_redraw)
	return result


func _draw() -> void:
	var style := UiKit.box(Color(0.55, 0.58, 0.62, 0.95) if is_pressed() else Color(0.8, 0.82, 0.85, 0.82), 0.0)
	style.set_corner_radius_all(14)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	var columns := 3
	var rows := maxi(2, int((size.y - 50.0) / 32.0))
	for column in range(columns):
		for row in range(rows):
			var point := Vector2(size.x * (column + 1) / float(columns + 1), 24.0 + row * (size.y - 66.0) / maxf(1.0, rows - 1.0))
			draw_circle(point, 9.0, Color(0.22, 0.23, 0.26), true, -1.0, true)
			draw_circle(point, 9.0, Color.WHITE, false, 2.0, true)
	draw_string(UiKit.font(900), Vector2(0, size.y - 10.0), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, Color(0.08, 0.09, 0.12))
