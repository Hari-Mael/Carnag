class_name UiRoundButton
extends Button

var icon_id := ""
var fill := UiKit.GLASS
var ink := Color.WHITE


static func create(id: String, diameter: float, color: Color = UiKit.GLASS) -> UiRoundButton:
	var result := UiRoundButton.new()
	result.icon_id = id
	result.fill = color
	result.custom_minimum_size = Vector2(diameter, diameter)
	result.size = result.custom_minimum_size
	result.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		result.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	result.button_down.connect(result.queue_redraw)
	result.button_up.connect(result.queue_redraw)
	return result


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 3.0
	draw_circle(center, radius, fill.lightened(0.3) if button_pressed or is_pressed() else fill, true, -1.0, true)
	draw_circle(center, radius, Color(1, 1, 1, 0.85), false, 3.0, true)
	var u := radius * 0.5
	var width := maxf(3.0, radius * 0.11)
	match icon_id:
		"left":
			_line([Vector2(0.45, -0.8), Vector2(-0.4, 0.0), Vector2(0.45, 0.8)], center, u, width * 1.6)
		"right":
			_line([Vector2(-0.45, -0.8), Vector2(0.4, 0.0), Vector2(-0.45, 0.8)], center, u, width * 1.6)
		"pause":
			draw_rect(Rect2(center + Vector2(-0.55, -0.65) * u, Vector2(0.35, 1.3) * u), ink)
			draw_rect(Rect2(center + Vector2(0.2, -0.65) * u, Vector2(0.35, 1.3) * u), ink)
		"view":
			_line([Vector2(-1.0, -0.4), Vector2(0.3, -0.4), Vector2(0.3, 0.5), Vector2(-1.0, 0.5), Vector2(-1.0, -0.4)], center, u, width)
			_line([Vector2(0.3, 0.0), Vector2(1.0, -0.45), Vector2(1.0, 0.55), Vector2(0.3, 0.1)], center, u, width)
		"horn":
			_line([Vector2(-0.9, -0.25), Vector2(-0.35, -0.25), Vector2(0.35, -0.8), Vector2(0.35, 0.8), Vector2(-0.35, 0.25), Vector2(-0.9, 0.25), Vector2(-0.9, -0.25)], center, u, width)
			draw_arc(center + Vector2(0.45, 0) * u, 0.5 * u, -0.9, 0.9, 12, ink, width, true)
		"belt":
			draw_circle(center + Vector2(0, -0.6) * u, 0.28 * u, ink)
			_line([Vector2(-0.55, 0.85), Vector2(-0.45, -0.1), Vector2(0.45, -0.1), Vector2(0.55, 0.85)], center, u, width)
			_line([Vector2(0.45, -0.15), Vector2(-0.4, 0.75)], center, u, width * 1.4)
		"door":
			_line([Vector2(-0.55, 0.85), Vector2(-0.55, -0.85), Vector2(0.55, -0.85), Vector2(0.55, 0.85), Vector2(-0.55, 0.85)], center, u, width)
			draw_circle(center + Vector2(0.22, 0.05) * u, 0.13 * u, ink)
		"hazard":
			_line([Vector2(0.0, -0.85), Vector2(0.85, 0.7), Vector2(-0.85, 0.7), Vector2(0.0, -0.85)], center, u, width)
			draw_rect(Rect2(center + Vector2(-0.08, -0.35) * u, Vector2(0.16, 0.7) * u), ink)
			draw_circle(center + Vector2(0.0, 0.45) * u, 0.1 * u, ink)


func _line(points: Array, center: Vector2, unit: float, width: float) -> void:
	var path := PackedVector2Array()
	for point in points:
		path.append(center + point * unit)
	draw_polyline(path, ink, width, true)
