class_name SteeringWheelHud
extends Control

signal steer_dragged(value: float)

var _dragging := false

const MAX_DEGREES := 120.0
const RIM_COLOR := Color(0.1, 0.1, 0.1)
const SPOKE_COLOR := Color(0.14, 0.14, 0.14)
const HUB_COLOR := Color(0.25, 0.25, 0.27)

var _steer := 0.0


func set_steer(value: float) -> void:
	if is_equal_approx(value, _steer):
		return
	_steer = value
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.45
	draw_arc(center, radius, 0.0, TAU, 64, RIM_COLOR, radius * 0.18)
	var angle := deg_to_rad(-_steer * MAX_DEGREES)
	for spoke_offset in [0.0, TAU / 3.0, TAU * 2.0 / 3.0]:
		var direction := Vector2(cos(angle + spoke_offset), sin(angle + spoke_offset))
		draw_line(center, center + direction * radius, SPOKE_COLOR, radius * 0.16)
	draw_circle(center, radius * 0.28, HUB_COLOR)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		_dragging = event.pressed
		if _dragging:
			_update_from(event.position)
		else:
			steer_dragged.emit(0.0)
			set_steer(0.0)
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _dragging:
		_update_from(event.position)


func _update_from(position: Vector2) -> void:
	var offset := position - size * 0.5
	var degrees := rad_to_deg(atan2(offset.x, -offset.y))
	var value := clampf(degrees / MAX_DEGREES, -1.0, 1.0)
	steer_dragged.emit(value)
	set_steer(value)
