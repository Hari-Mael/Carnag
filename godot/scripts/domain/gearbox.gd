class_name Gearbox
extends RefCounted

const GEAR_COUNT := 5
const GEAR_MAX_KMH := [25.0, 45.0, 65.0, 85.0, 100.0]
const REVERSE_MAX_KMH := 20.0

var _gear: int = 1
var _reverse: bool = false
var _clutch: bool = false


func gear() -> int:
	return _gear


func is_reverse() -> bool:
	return _reverse


func clutch_down() -> bool:
	return _clutch


func set_clutch(pressed: bool) -> void:
	_clutch = pressed


func max_speed_kmh(vehicle_factor: float) -> float:
	if _reverse:
		return REVERSE_MAX_KMH * vehicle_factor
	return float(GEAR_MAX_KMH[_gear - 1]) * vehicle_factor


func label() -> String:
	if _reverse:
		return "Marche arrière"
	return "Rapport %d / %d" % [_gear, GEAR_COUNT]


func shift_up() -> bool:
	if not _clutch or _reverse or _gear >= GEAR_COUNT:
		return false
	_gear += 1
	return true


func shift_down() -> bool:
	if not _clutch or _reverse or _gear <= 1:
		return false
	_gear -= 1
	return true


func toggle_reverse(stopped: bool) -> bool:
	if not stopped:
		return false
	_reverse = not _reverse
	_gear = 1
	return true


func auto_select(speed_kmh: float, vehicle_factor: float) -> void:
	if _reverse:
		return
	for index in range(GEAR_COUNT):
		if float(GEAR_MAX_KMH[index]) * vehicle_factor >= speed_kmh:
			_gear = index + 1
			return
	_gear = GEAR_COUNT
