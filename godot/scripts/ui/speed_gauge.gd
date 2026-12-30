class_name SpeedGauge
extends Control

var _speed := 0.0
var _limit := 90.0


func set_values(speed: float, limit: float) -> void:
	_speed = speed
	_limit = maxf(limit, 1.0)
	queue_redraw()


func _draw() -> void:
	var center := Vector2(size.x * 0.5, -size.x * 0.28)
	var radius := size.x * 0.66
	var from := deg_to_rad(125.0)
	var to := deg_to_rad(55.0)
	var ratio := clampf(_speed / 90.0, 0.0, 1.0)
	draw_arc(center, radius, from, to, 48, Color(0.05, 0.06, 0.08, 0.7), 24.0, true)
	var color := UiKit.BLUE if ratio < 0.15 else (UiKit.GREEN if ratio < 0.3 else (UiKit.YELLOW if _speed < _limit * 0.9 else UiKit.RED))
	if ratio > 0.005:
		draw_arc(center, radius, from, lerpf(from, to, ratio), 48, color, 18.0, true)
	var font := UiKit.font(900)
	var text := str(int(_speed))
	draw_string_outline(font, Vector2(0, 34), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, 6, Color.BLACK)
	draw_string(font, Vector2(0, 34), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, Color.WHITE)
	draw_string(UiKit.font(700), Vector2(size.x * 0.5 + 34.0, 32), "Km/h", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
