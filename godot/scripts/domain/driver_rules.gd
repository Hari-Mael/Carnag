class_name DriverRules
extends RefCounted

const DRIVER_COUNT := 5
const MEAL_AFTER_MINUTES := 360.0
const PAUSE_AFTER_MINUTES := 120.0
const MEAL_DURATION_HOURS := 1.0
const PAUSE_DURATION_HOURS := 0.25
const FATIGUE_LIMIT := 85.0
const FATIGUE_PER_DRIVING_HOUR := 13.2
const MEAL_RECOVERY := 55.0
const PAUSE_RECOVERY := 18.0
const OVERNIGHT_RECOVERY := 40.0
const SLOWDOWN_FACTOR := 0.6

var _fatigue: Array = []
var _current: int = 0
var _minutes_since_meal: float = 0.0
var _minutes_since_pause: float = 0.0


func _init() -> void:
	_fatigue.resize(DRIVER_COUNT)
	for index in range(DRIVER_COUNT):
		_fatigue[index] = 0.0


func current_index() -> int:
	return _current


func current_fatigue() -> float:
	return float(_fatigue[_current])


func fatigue_of(index: int) -> float:
	return float(_fatigue[index])


func minutes_until_meal() -> float:
	return maxf(0.0, MEAL_AFTER_MINUTES - _minutes_since_meal)


func minutes_until_pause() -> float:
	return maxf(0.0, PAUSE_AFTER_MINUTES - _minutes_since_pause)


func meal_due() -> bool:
	return _minutes_since_meal >= MEAL_AFTER_MINUTES


func pause_due() -> bool:
	return not meal_due() and _minutes_since_pause >= PAUSE_AFTER_MINUTES


func blocks_driving() -> bool:
	return meal_due() or pause_due()


func speed_factor() -> float:
	return SLOWDOWN_FACTOR if current_fatigue() > FATIGUE_LIMIT else 1.0


func add_driving_hours(hours: float) -> void:
	if hours <= 0.0:
		return
	var minutes := hours * 60.0
	_minutes_since_meal += minutes
	_minutes_since_pause += minutes
	_fatigue[_current] = minf(100.0, float(_fatigue[_current]) + hours * FATIGUE_PER_DRIVING_HOUR)


func register_meal() -> void:
	_minutes_since_meal = 0.0
	_minutes_since_pause = 0.0
	_recover_all(MEAL_RECOVERY)


func register_pause() -> void:
	_minutes_since_pause = 0.0
	_recover_all(PAUSE_RECOVERY)


func register_overnight_rest() -> void:
	_minutes_since_meal = 0.0
	_minutes_since_pause = 0.0
	_recover_all(OVERNIGHT_RECOVERY)


func change_driver() -> bool:
	var best := -1
	for index in range(DRIVER_COUNT):
		if index == _current:
			continue
		if best < 0 or float(_fatigue[index]) < float(_fatigue[best]):
			best = index
	if best < 0:
		return false
	_current = best
	return true


func _recover_all(amount: float) -> void:
	for index in range(DRIVER_COUNT):
		_fatigue[index] = maxf(0.0, float(_fatigue[index]) - amount)
