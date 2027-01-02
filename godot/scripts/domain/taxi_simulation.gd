class_name TaxiSimulation
extends RefCounted

signal log_message(message: String)
signal game_over
signal journey_completed

var _circuits: Array
var _road_traffic: Array
var _rng
var _vehicle: Dictionary
var _circuit: Dictionary = {}
var _segment_weather: Array = []
var _reservations: Array = []
var _current_step: int = 0
var _segment_progress_km: float = 0.0
var _money: int = GameData.STARTING_ARIARY
var _fuel: float = VehicleCondition.fuel_reservoir_liters("gasoil")
var _condition := VehicleCondition.new()
var _fuel_type: String = "gasoil"
var _start_hour: float = 9.0
var _belt_fastened: bool = false
var _journey_time: float = 0.0
var _under_repair: bool = false
var _repair_remaining: float = 0.0
var _game_over: bool = false
const MIN_DEPARTURE_PASSENGERS := 5
var _has_departed: bool = false
var _boarded: int = 0
var _month: int = 12
var _segment_incident_done: bool = false
var _driver := DriverRules.new()


func _init(circuits: Array, vehicle: Dictionary, rng, road_traffic: Array = [], initial_fuel: float = GameData.GAUGE_MAX, month: int = 12) -> void:
	_circuits = circuits
	_vehicle = vehicle
	_rng = rng
	_road_traffic = road_traffic
	_month = month
	select_circuit(String(circuits[0]["id"]))
	_fuel = initial_fuel / 100.0 * VehicleCondition.fuel_reservoir_liters(_fuel_type)


func circuits() -> Array:
	return _circuits


func month() -> int:
	return _month


func departure_region_weather_chances(step: int) -> Dictionary:
	var region: Dictionary = Regions.by_name(String(cities()[step]["region"]))
	return _weather_chances(region)


func active_circuit_id() -> String:
	return String(_circuit["id"])


func cities() -> Array:
	return _circuit["cities"]


func vehicle() -> Dictionary:
	return _vehicle


func capacity() -> int:
	return int(_vehicle["capacity"])


func reservations() -> Array:
	return _reservations.duplicate()


func current_step() -> int:
	return _current_step


func money() -> int:
	return _money


func fuel() -> float:
	return _fuel / VehicleCondition.fuel_reservoir_liters(_fuel_type) * GameData.GAUGE_MAX


func fuel_liters() -> float:
	return _fuel


func fuel_reservoir() -> float:
	return VehicleCondition.fuel_reservoir_liters(_fuel_type)


func health() -> float:
	return _condition.average()


func part(part_name: String) -> float:
	return _condition.part(part_name)


func parts() -> Dictionary:
	return _condition.parts()


func fuel_type() -> String:
	return _fuel_type


func start_hour() -> float:
	return _start_hour


func clock_hour() -> float:
	return fmod(_start_hour + _journey_time, 24.0)


func belt_fastened() -> bool:
	return _belt_fastened


func toggle_belt() -> bool:
	_belt_fastened = not _belt_fastened
	log_message.emit("Ceinture mise." if _belt_fastened else "⚠️ Ceinture enlevée !")
	return _belt_fastened


func is_station_here() -> bool:
	return not is_journey_completed()


func can_change_departure() -> bool:
	return not _has_departed and _current_step == 0 and _reservations.is_empty() and not _game_over


func set_start_hour(hour: float) -> bool:
	if not can_change_departure():
		return false
	_start_hour = hour
	log_message.emit("Heure de départ : %02dh00." % int(hour))
	return true


func set_fuel_type(fuel_type_id: String) -> bool:
	if not can_change_departure() or not VehicleCondition.FUEL_TYPES.has(fuel_type_id):
		return false
	_fuel_type = fuel_type_id
	_fuel = fuel_reservoir()
	log_message.emit("Carburant : %s." % VehicleCondition.fuel_label(fuel_type_id))
	return true


func journey_time() -> float:
	return _journey_time


func under_repair() -> bool:
	return _under_repair


func repair_remaining() -> float:
	return _repair_remaining


func is_game_over() -> bool:
	return _game_over


func is_journey_completed() -> bool:
	return _current_step >= cities().size() - 1


func can_act() -> bool:
	return not _game_over and not is_journey_completed()


func can_drive() -> bool:
	return can_act() and not _under_repair and not _driver.blocks_driving()


func driver_index() -> int:
	return _driver.current_index()


func driver_fatigue() -> float:
	return _driver.current_fatigue()


func meal_due() -> bool:
	return _driver.meal_due()


func pause_due() -> bool:
	return _driver.pause_due()


func minutes_until_meal() -> float:
	return _driver.minutes_until_meal()


func minutes_until_pause() -> float:
	return _driver.minutes_until_pause()


func take_meal() -> bool:
	if _game_over or _under_repair:
		return false
	_journey_time += DriverRules.MEAL_DURATION_HOURS
	_driver.register_meal()
	log_message.emit("Repas pris : %.0f h. Les chauffeurs se reposent." % DriverRules.MEAL_DURATION_HOURS)
	return true


func take_pause() -> bool:
	if _game_over or _under_repair:
		return false
	_journey_time += DriverRules.PAUSE_DURATION_HOURS
	_driver.register_pause()
	log_message.emit("Pause de 15 minutes.")
	return true


func change_driver() -> bool:
	if _game_over or _under_repair:
		return false
	if not _driver.change_driver():
		return false
	log_message.emit("Chauffeur %d prend le volant (fatigue %.0f %%)." % [_driver.current_index() + 1, _driver.current_fatigue()])
	return true


func can_change_vehicle() -> bool:
	return can_act() and _current_step == 0 and _reservations.is_empty()


func current_weather() -> Dictionary:
	if is_journey_completed():
		return GameData.weather("clear")
	return GameData.weather(String(_segment_weather[_current_step]))


func segment_length_km() -> float:
	if is_journey_completed():
		return 0.0
	var c := cities()
	return float(c[_current_step + 1]["km"]) - float(c[_current_step]["km"])


func remaining_km() -> float:
	return maxf(0.0, segment_length_km() - _segment_progress_km)


func progress_fraction() -> float:
	var c := cities()
	var total: float = float(c[c.size() - 1]["km"])
	if total <= 0.0:
		return 0.0
	return clampf((float(c[_current_step]["km"]) + _segment_progress_km) / total, 0.0, 1.0)


func select_circuit(circuit_id: String) -> bool:
	var found: Dictionary = {}
	for candidate in _circuits:
		if String(candidate["id"]) == circuit_id:
			found = candidate
			break
	if found.is_empty():
		log_message.emit("Circuit introuvable : %s" % circuit_id)
		return false
	_circuit = found
	_segment_weather = []
	for step in range(cities().size() - 1):
		var region: Dictionary = Regions.by_name(String(cities()[step]["region"]))
		_segment_weather.append(_draw_weather(region))
	_current_step = 0
	_segment_progress_km = 0.0
	_money = GameData.STARTING_ARIARY
	_fuel = VehicleCondition.fuel_reservoir_liters(_fuel_type)
	_condition = VehicleCondition.new()
	_journey_time = 0.0
	_under_repair = false
	_repair_remaining = 0.0
	_game_over = false
	_has_departed = false
	_boarded = 0
	_segment_incident_done = false
	_driver = DriverRules.new()
	_reservations.clear()
	log_message.emit("Circuit : %s | Départ : %s | Arrivée : %s" % [String(_circuit["name"]), String(_circuit["departure"]), String(_circuit["arrival"])])
	log_message.emit("Météo du tronçon 1 : %s." % String(current_weather()["label"]))
	_log_segment_advisory()
	log_status()
	return true


func select_vehicle(vehicle_data: Dictionary) -> bool:
	if _game_over or _has_departed or _current_step != 0 or not _reservations.is_empty():
		log_message.emit("Tsy azo ovaina ny fiara rehefa nanomboka ny dia.")
		return false
	_vehicle = vehicle_data
	log_message.emit("Fiara voafidy : %s (%d toerana)." % [String(_vehicle["name"]), capacity()])
	return true


func book_ticket(passenger_name: String, days: int, destination_index: int, method_id: String) -> bool:
	if _game_over:
		log_message.emit("Famandrihana tsy azo atao rehefa vita ny lalao.")
		return false
	var clean_name := passenger_name.strip_edges()
	if clean_name.is_empty():
		log_message.emit("Anarana mpandeha tsy mety.")
		return false
	if days < 1 or days > GameData.MAX_BOOKING_DAYS:
		log_message.emit("La famandrihana dia azo atao 1 ka hatramin'ny %d andro mialoha." % GameData.MAX_BOOKING_DAYS)
		return false
	if destination_index <= _current_step or destination_index >= cities().size():
		log_message.emit("Toerana fidirana tsy mety.")
		return false
	if _reservations.size() >= capacity():
		log_message.emit("Feno ny fiara.")
		return false
	var c := cities()
	var price: int = int(c[destination_index]["price"]) - int(c[_current_step]["price"])
	_reservations.append({"name": clean_name, "days": days, "price": price, "dest": destination_index, "method": method_id})
	_money += price
	log_message.emit("Voasoratra : %s, %d Ar, %s, arrivée à %s." % [clean_name, price, GameData.purchase_label(method_id), String(c[destination_index]["name"])])
	return true


func has_departed() -> bool:
	return _has_departed


func boarded_count() -> int:
	return _boarded


func waiting_to_board() -> int:
	return maxi(0, _reservations.size() - _boarded)


func board_next() -> bool:
	if _game_over or _has_departed or _current_step != 0 or _boarded >= _reservations.size():
		return false
	_boarded += 1
	log_message.emit("Passager à bord : %s." % String(_reservations[_boarded - 1]["name"]))
	return true


func depart_from_station() -> bool:
	if _game_over or _has_departed or _current_step != 0:
		return false
	var minimum := mini(MIN_DEPARTURE_PASSENGERS, capacity())
	if _reservations.size() < minimum:
		log_message.emit("Il faut au moins %d passagers réservés pour partir." % minimum)
		return false
	if _boarded < _reservations.size():
		log_message.emit("Attends que tous les passagers soient à bord.")
		return false
	_has_departed = true
	log_message.emit("Départ de la gare à %02dh%02d." % [int(clock_hour()), int(fmod(clock_hour() * 60.0, 60.0))])
	return true


func drive(distance_km: float) -> void:
	if not can_drive() or distance_km <= 0.0:
		return
	var km_driven := minf(distance_km, remaining_km())
	if km_driven <= 0.0:
		return
	_has_departed = true
	if _segment_alert() and not _segment_incident_done and _rng.randf() < GameData.SECURITY_INCIDENT_PER_KM * km_driven:
		_segment_incident_done = true
		_security_incident()
	var c := cities()
	var here: Dictionary = GameData.road_condition(String(c[_current_step]["condition"]))
	var ahead: Dictionary = GameData.road_condition(String(c[mini(_current_step + 1, c.size() - 1)]["condition"]))
	var condition := {
		"fuel": (float(here["fuel"]) + float(ahead["fuel"])) * 0.5,
		"damage": (float(here["damage"]) + float(ahead["damage"])) * 0.5,
	}
	var weather := current_weather()
	var fuel_factor: float = float(condition["fuel"]) * float(_vehicle["fuel"]) * float(weather["fuel"])
	_fuel = clampf(_fuel - km_driven * 0.10 * fuel_factor * VehicleCondition.fuel_consumption(_fuel_type), 0.0, fuel_reservoir())
	_condition.wear(km_driven, float(condition["damage"]))
	var hours := km_driven / _effective_speed()
	_journey_time += hours
	_driver.add_driving_hours(hours)
	_segment_progress_km += km_driven
	_simulate_encounter()
	_check_breakdown()
	if _fuel <= 0.0 or health() <= 0.0:
		_game_over = true
		log_message.emit("Game Over !")
		game_over.emit()


func collide() -> void:
	_condition.wear(15.0, 2.0)
	log_message.emit("Collision : le véhicule est abîmé.")


func refuel(percent: float) -> bool:
	if _game_over or _under_repair or percent <= 0.0:
		return false
	if not is_station_here():
		log_message.emit("Pas de station ici.")
		return false
	var amount := minf(percent / GameData.GAUGE_MAX * fuel_reservoir(), fuel_reservoir() - _fuel)
	var cost: int = int(ceil(amount * VehicleCondition.fuel_price_per_liter(_fuel_type)))
	if amount <= 0.0 or cost > _money:
		log_message.emit("Tsy azo atao ny fameno solika.")
		return false
	_fuel = clampf(_fuel + amount, 0.0, fuel_reservoir())
	_money -= cost
	log_message.emit("Solika nampiana : %.1f L (%d Ar)." % [amount, cost])
	return true


func repair(percent: float) -> bool:
	if _game_over or _under_repair or percent <= 0.0:
		return false
	if not is_station_here():
		log_message.emit("Pas de garage ici.")
		return false
	var amount := minf(percent, _condition.missing_percent())
	var cost: int = int(ceil(maxf(float(VehicleCondition.REPAIR_MIN_COST), _condition.repair_quote(amount))))
	if amount <= 0.0 or cost > _money:
		log_message.emit("Tsy azo atao ny fanamboarana.")
		return false
	_condition.repair(amount)
	_money -= cost
	_journey_time += amount / GameData.REPAIR_SPEED_PERCENT_PER_HOUR
	log_message.emit("Fanamboarana : %.1f %% (%d Ar)." % [amount, cost])
	return true


func arrive() -> bool:
	if not can_act():
		return false
	if remaining_km() > GameData.ARRIVAL_TOLERANCE_KM:
		log_message.emit("Tsy mbola tonga : %.1f km no tsy mbola lany." % remaining_km())
		return false
	_current_step += 1
	_segment_progress_km = 0.0
	var c := cities()
	var arrived: Dictionary = c[_current_step]
	var alighting := 0
	var kept: Array = []
	for reservation in _reservations:
		if int(reservation["dest"]) == _current_step:
			alighting += 1
		else:
			kept.append(reservation)
	_reservations = kept
	if alighting > 0:
		log_message.emit("%d passager(s) nidina any %s." % [alighting, String(arrived["name"])])
	if bool(arrived["control"]):
		_money -= GameData.CONTROL_FEE
	if bool(arrived["coop"]):
		_money -= GameData.COOPERATIVE_FEE
	if not is_journey_completed():
		_take_meal_break()
	if bool(arrived["overnight"]):
		_take_overnight_stop()
	if not is_journey_completed() and String(_segment_weather[_current_step]) == "cyclone":
		var wait: float = _rng.randf_range(GameData.CYCLONE_WAIT_MIN_HOURS, GameData.CYCLONE_WAIT_MAX_HOURS)
		_journey_time += wait
		log_message.emit("Coupure de route par le cyclone : attente de %.1f h." % wait)
	log_message.emit("Tonga tao amin'ny %s (%s). Fotoana rehetra : %.1f h." % [String(arrived["name"]), String(arrived["region"]), _journey_time])
	_segment_incident_done = false
	if not is_journey_completed():
		log_message.emit("Météo du tronçon %d : %s." % [_current_step + 1, String(current_weather()["label"])])
		_log_segment_advisory()
	log_status()
	if is_journey_completed():
		journey_completed.emit()
	return true


func advance_repair(hours: float) -> void:
	if not _under_repair or hours <= 0.0:
		return
	_repair_remaining -= hours
	_journey_time += hours
	if _repair_remaining <= 0.0:
		_under_repair = false
		_repair_remaining = 0.0
		_condition.repair(GameData.REPAIR_RECOVERY_PERCENT)
		log_message.emit("Vita ny fanamboarana ; afaka mandeha indray ny fiara.")


func log_status() -> void:
	log_message.emit("Ariary : %d | Solika : %.1f %% | Fiara : %.1f %% | Mpandeha : %d/%d" % [_money, _fuel, health(), _reservations.size(), capacity()])


func _weather_chances(region: Dictionary) -> Dictionary:
	var rainy := GameData.is_rainy_season(_month)
	var cyclone_exposure: float = float(region.get("cyclone_exposure", 0.0))
	var rain_exposure: float = float(region.get("rain_exposure", 0.0))
	var fog_exposure: float = float(region.get("fog_exposure", 0.0))
	var cyclone: float = 0.0
	if rainy and GameData.is_cyclone_peak(_month):
		cyclone = cyclone_exposure * GameData.CYCLONE_PEAK_CHANCE
	var rain: float = rain_exposure * (GameData.RAINY_SEASON_RAIN_CHANCE if rainy else GameData.DRY_SEASON_RAIN_CHANCE)
	var fog: float = fog_exposure * (GameData.RAINY_SEASON_FOG_CHANCE if rainy else GameData.DRY_SEASON_FOG_CHANCE)
	return {"cyclone": cyclone, "rain": rain, "fog": fog}


func _draw_weather(region: Dictionary) -> String:
	var chances := _weather_chances(region)
	var roll: float = _rng.randf()
	var cyclone_limit: float = float(chances["cyclone"])
	var rain_limit: float = cyclone_limit + float(chances["rain"])
	var fog_limit: float = rain_limit + float(chances["fog"])
	if roll < cyclone_limit:
		return "cyclone"
	if roll < rain_limit:
		return "rain"
	if roll < fog_limit:
		return "fog"
	return "clear"


func _simulate_encounter() -> void:
	if _road_traffic.is_empty():
		return
	var index: int = mini(_road_traffic.size() - 1, int(floor(_rng.randf_range(0.0, float(_road_traffic.size())))))
	var encountered: Dictionary = _road_traffic[index]
	_journey_time += float(encountered["delay"])
	log_message.emit("Croisement : %s (%s) roule à %d km/h ; retard %.2f h." % [String(encountered["name"]), String(encountered["label"]), int(encountered["speed"]), float(encountered["delay"])])


func _check_breakdown() -> void:
	if _game_over:
		return
	var chance: float = minf(1.0, GameData.BREAKDOWN_CHANCE * float(current_weather()["breakdown"]))
	if health() < GameData.BREAKDOWN_HEALTH_THRESHOLD and _rng.randf() < chance:
		_repair_remaining = _rng.randf_range(3.0, 24.0)
		_under_repair = true
		log_message.emit("Simba ny fiara ! Fotoana fanamboarana : %.1f h." % _repair_remaining)


func _take_meal_break() -> void:
	if _game_over:
		return
	var duration: float = _rng.randf_range(1.0, 1.5)
	_journey_time += duration
	_driver.register_meal()
	log_message.emit("Fiantsorohana sakafo : %.1f h." % duration)


func _take_overnight_stop() -> void:
	if _game_over:
		return
	var duration: float = _rng.randf_range(9.0, 14.0)
	_journey_time += duration
	_driver.register_overnight_rest()
	log_message.emit("Fijanonana alina : %.1f h." % duration)


func _segment_average_speed() -> float:
	var c := cities()
	var duration: float = float(c[_current_step + 1]["hours"]) - float(c[_current_step]["hours"])
	var length := segment_length_km()
	if duration > 0.0 and length > 0.0:
		return length / duration
	return GameData.DEFAULT_SPEED_KMH


func _effective_speed() -> float:
	return _segment_average_speed() * float(_vehicle["speed"]) * float(current_weather()["speed"]) * _driver.speed_factor()


func _segment_alert() -> bool:
	if is_journey_completed():
		return false
	return bool(cities()[_current_step].get("alert", false))


func _log_segment_advisory() -> void:
	if _segment_alert():
		log_message.emit("Tronçon à vigilance renforcée : rouler de jour, en convoi si possible, et éviter les arrêts isolés.")


func _security_incident() -> void:
	var escorted := _money >= GameData.SECURITY_ESCORT_FEE
	var wait: float = 0.0
	if escorted:
		_money -= GameData.SECURITY_ESCORT_FEE
		wait = _rng.randf_range(GameData.SECURITY_WAIT_ESCORTED_MIN_HOURS, GameData.SECURITY_WAIT_ESCORTED_MAX_HOURS)
	else:
		wait = _rng.randf_range(GameData.SECURITY_WAIT_UNESCORTED_MIN_HOURS, GameData.SECURITY_WAIT_UNESCORTED_MAX_HOURS)
	_journey_time += wait
	var outcome := "Escorte payée (%d Ar)." % GameData.SECURITY_ESCORT_FEE if escorted else "Pas d'escorte disponible."
	log_message.emit("Alerte sécurité : signalement de vol sur ce tronçon. %s Attente de %.1f h avant de repartir en convoi." % [outcome, wait])

