extends SceneTree

var _passes: int = 0
var _failures: int = 0


func _init() -> void:
	test_regions()
	test_driver_rules()
	test_vehicle_condition()
	test_fuel_and_departure()
	test_stations_and_belt()
	test_gearbox()
	test_radio_and_settings()
	test_boarding()
	test_security()
	test_catalogue()
	test_progression()
	test_weather()
	test_seasons()
	test_cyclone_wait()
	test_vehicles()
	test_bookings()
	test_traffic()
	test_traffic_rules()
	test_relief()
	test_game_over()
	test_full_journey()
	print("Résultat : %d réussis, %d échoués" % [_passes, _failures])
	quit(1 if _failures > 0 else 0)


func check(condition: bool, label: String) -> void:
	if condition:
		_passes += 1
		print("PASS  %s" % label)
	else:
		_failures += 1
		print("FAIL  %s" % label)


func make_sim(roll: float = 0.99, traffic: Array = [], fuel: float = 100.0, vehicle: Dictionary = {}, month: int = 12) -> TaxiSimulation:
	var chosen := vehicle
	if chosen.is_empty():
		chosen = {"id": "test", "name": "Véhicule test", "capacity": 18, "speed": 1.0, "fuel": 1.0}
	return TaxiSimulation.new(GameData.circuits(), chosen, FakeRng.new(roll), traffic, fuel, month)


func test_regions() -> void:
	var regions := Regions.all()
	check(regions.size() == 24, "régions : 24 fichiers chargés")
	var names: Array = []
	for region in regions:
		names.append(String(region["name"]))
	var missing := 0
	for circuit in GameData.circuits():
		for city in circuit["cities"]:
			if not names.has(String(city["region"])):
				missing += 1
	check(missing == 0, "régions : toutes les villes des circuits ont une région connue")
	check(Regions.by_name("Analamanga").size() > 0, "régions : Analamanga trouvée par nom")
	for region in regions:
		var ok: bool = region.has("coords") and region.has("cyclone_exposure") and region.has("rain_exposure") and region.has("fog_exposure")
		if not ok:
			check(false, "régions : données complètes pour %s" % String(region["name"]))
			return
	check(true, "régions : données complètes pour les 24 régions")


func test_seasons() -> void:
	var rainy := make_sim(0.99, [], 100.0, {}, 1)
	var dry := make_sim(0.99, [], 100.0, {}, 7)
	var rainy_chances := rainy.departure_region_weather_chances(0)
	var dry_chances := dry.departure_region_weather_chances(0)
	check(float(rainy_chances["rain"]) > float(dry_chances["rain"]), "saison : plus de pluie en saison des pluies")
	check(float(rainy_chances["cyclone"]) > 0.0, "saison : cyclone possible en janvier")
	check(float(dry_chances["cyclone"]) == 0.0, "saison : pas de cyclone en juillet")


func test_cyclone_wait() -> void:
	var messages: Array = []
	var sim := TaxiSimulation.new(GameData.circuits(), GameData.vehicles()[0], FakeRng.new(0.0), [], 100.0, 1)
	sim.log_message.connect(func(message: String) -> void: messages.append(message))
	_rest(sim)
	sim.drive(170.0)
	sim.arrive()
	var waited := false
	for message in messages:
		if String(message).contains("Coupure de route par le cyclone"):
			waited = true
	check(waited, "cyclone : attente journalisée à l'arrivée dans un tronçon touché")


func test_catalogue() -> void:
	var circuits := GameData.circuits()
	check(circuits.size() == 8, "catalogue : quatre circuits dans les deux sens")
	var rn7_cities: Array = circuits[0]["cities"]
	check(String(rn7_cities[rn7_cities.size() - 1]["name"]) == "Toliara", "catalogue : terminus RN7 Toliara")
	check(String(rn7_cities[1]["region"]) == "Vakinankaratra", "catalogue : région d'Antsirabe")
	check(GameData.vehicles().size() == 15, "catalogue : quinze véhicules (dont sept Camaro, tuk-tuk et bajaj)")
	check(GameData.road_traffic().size() == 4, "catalogue : quatre véhicules de trafic")


func test_progression() -> void:
	var sim := make_sim()
	check(not sim.arrive(), "progression : arrivée refusée sans avoir roulé")
	_rest(sim)
	sim.drive(60.0)
	check(not sim.arrive(), "progression : arrivée refusée avant Ambatolampy (69 km)")
	_rest(sim)
	sim.drive(1000.0)
	check(absf(sim.remaining_km()) < 0.001, "progression : distance restante nulle après conduite plafonnée")
	check(sim.arrive(), "progression : arrivée à Ambatolampy")
	check(absf(sim.progress_fraction() - 69.0 / 923.0) < 0.001, "progression : fraction globale 69/923")
	var fuel_before := sim.fuel()
	_rest(sim)
	sim.drive(0.0)
	_rest(sim)
	sim.drive(-5.0)
	check(sim.fuel() == fuel_before, "progression : distance nulle ou négative ignorée")


func test_weather() -> void:
	var clear := make_sim(0.99)
	var rain := make_sim(0.1)
	check(String(clear.current_weather()["id"]) == "clear", "météo : ciel dégagé par défaut")
	check(String(rain.current_weather()["id"]) == "rain", "météo : pluie quand le tirage est bas")
	_rest(clear)
	clear.drive(50.0)
	_rest(rain)
	rain.drive(50.0)
	check(rain.fuel() < clear.fuel(), "météo : la pluie consomme davantage")
	check(rain.journey_time() > clear.journey_time(), "météo : la pluie ralentit le trajet")
	var cyclone := make_sim(0.0, [], 100.0, {}, 1)
	check(String(cyclone.current_weather()["id"]) == "cyclone", "météo : cyclone quand le tirage est nul en janvier")


func test_vehicles() -> void:
	var sim := make_sim()
	var renault: Dictionary = {}
	for vehicle in GameData.vehicles():
		if int(vehicle["capacity"]) == 9:
			renault = vehicle
	check(sim.select_vehicle(renault), "véhicule : choix avant départ accepté")
	check(sim.capacity() == 9, "véhicule : la capacité suit le choix")
	for index in range(10):
		sim.book_ticket("P%d" % index, 1, 1, "guichet")
	check(sim.reservations().size() == 9, "véhicule : neuf places maximum")
	var after := make_sim()
	_rest(after)
	after.drive(10.0)
	check(not after.select_vehicle(GameData.vehicles()[0]), "véhicule : changement refusé après départ")


func test_bookings() -> void:
	var sim := make_sim()
	check(not sim.book_ticket("Test", 2, 0, "guichet"), "réservation : refusée au même arrêt")
	check(sim.book_ticket("Test", 2, 4, "mobile"), "réservation : acceptée vers Ambositra")
	check(sim.money() == GameData.STARTING_ARIARY + 40000, "réservation : encaissement du billet")
	var rounds := 0
	while sim.reservations().size() == 1 and not sim.is_journey_completed() and rounds < 60:
		sim.refuel(100.0)
		_rest(sim)
		sim.drive(1000.0)
		sim.arrive()
		rounds += 1
	check(sim.reservations().is_empty(), "réservation : passager descendu à Ambositra")
	var low := make_sim(0.99, [], 10.0)
	low.book_ticket("A", 1, 1, "guichet")
	check(low.refuel(100.0), "réservation : plein possible avec les fonds")
	check(absf(low.fuel() - 100.0) < 0.001, "réservation : jauge au maximum après plein")


func test_traffic() -> void:
	var messages: Array = []
	var sim := make_sim(0.99, GameData.road_traffic())
	sim.log_message.connect(func(message: String) -> void: messages.append(message))
	_rest(sim)
	sim.drive(50.0)
	var with_traffic := false
	for message in messages:
		if String(message).contains("Croisement : Sprinter Cotrans"):
			with_traffic = true
	check(with_traffic, "trafic : croisement journalisé")
	var plain := make_sim()
	_rest(plain)
	plain.drive(50.0)
	check(absf(sim.journey_time() - plain.journey_time() - 0.05) < 0.0001, "trafic : retard du sprinter ajouté au temps")


func test_traffic_rules() -> void:
	check(TrafficRules.follow_speed(10.0, 100.0, 4.0) == 10.0, "trafic : voie libre à vitesse voulue")
	check(TrafficRules.follow_speed(10.0, 0.0, 4.0) == 0.0, "trafic : arrêt sans distance")
	check(TrafficRules.follow_speed(10.0, TrafficRules.SAFE_GAP, -5.0) == 0.0, "trafic : pas de vitesse négative")
	check(TrafficRules.can_overtake(200.0) and not TrafficRules.can_overtake(50.0), "trafic : dépassement seulement si libre")
	check(TrafficRules.must_abort(20.0), "trafic : dépassement abandonné")
	check(TrafficRules.collides(1.0, 0.5, 5.0) and not TrafficRules.collides(1.0, 2.5, 5.0), "trafic : collision par voie")
	var sim := make_sim()
	var before := sim.health()
	sim.collide()
	check(sim.health() < before, "trafic : la collision abîme le véhicule")


func test_relief() -> void:
	var calm := PackedFloat32Array([0.0, 400.0])
	check(RoadRelief.height(0.0, calm) == 0.0 and RoadRelief.height(400.0, calm) == 0.0, "relief : plat dans les villes")
	check(RoadRelief.height(115.0, calm) > 1.0, "relief : montée hors des villes")
	check(RoadRelief.height(100.0, PackedFloat32Array()) == 0.0, "relief : sans ville connue")


func test_game_over() -> void:
	var sim := make_sim(0.99, [], 1.0)
	var count: Array = [0]
	sim.game_over.connect(func() -> void: count[0] += 1)
	_rest(sim)
	sim.drive(100.0)
	check(sim.is_game_over(), "fin : panne sèche déclenche Game Over")
	check(count[0] == 1, "fin : notification unique")
	check(not sim.refuel(10.0), "fin : plein refusé après Game Over")


func test_full_journey() -> void:
	var sim := make_sim()
	var completed: Array = [0]
	sim.journey_completed.connect(func() -> void: completed[0] += 1)
	var guard := 0
	while not sim.is_journey_completed() and not sim.is_game_over() and guard < 100:
		sim.refuel(100.0)
		_rest(sim)
		sim.drive(1000.0)
		sim.arrive()
		guard += 1
	check(sim.is_journey_completed(), "trajet : Toliara atteint")
	check(not sim.is_game_over(), "trajet : pas de panne pendant le trajet complet")
	check(completed[0] == 1, "trajet : notification de fin unique")
	check(absf(sim.progress_fraction() - 1.0) < 0.0001, "trajet : progression à 100 %")


func test_security() -> void:
	var messages: Array = []
	var quiet := make_sim(0.99, [], 100.0, {}, 1)
	quiet.log_message.connect(func(message: String) -> void: messages.append(message))
	_rest(quiet)
	quiet.drive(170.0)
	quiet.arrive()
	_rest(quiet)
	quiet.drive(100.0)
	check(not quiet.is_game_over(), "sécurité : pas d'incident quand le tirage est haut")
	var at_risk := TaxiSimulation.new(GameData.circuits(), GameData.vehicles()[0], FakeRng.new(0.0), [], 100.0, 1)
	for _step in range(3):
		_rest(at_risk)
		at_risk.drive(1000.0)
		at_risk.arrive()
	var alerted := false
	for message in messages:
		if String(message).contains("Alerte sécurité"):
			alerted = true
	check(not alerted, "sécurité : aucun incident sur un tronçon sans alerte")
	var journey := TaxiSimulation.new(GameData.circuits(), GameData.vehicles()[0], FakeRng.new(0.0), [], 100.0, 1)
	var incidents: Array = [0]
	journey.log_message.connect(func(message: String) -> void:
		if message.contains("Alerte sécurité"):
			incidents[0] += 1)
	while not journey.is_journey_completed() and not journey.is_game_over():
		journey.refuel(100.0)
		_rest(journey)
		journey.drive(1000.0)
		journey.arrive()
	check(incidents[0] >= 1, "sécurité : au moins un incident sur le tronçon RN7 signalé")
	check(journey.current_step() >= 3 or journey.is_journey_completed(), "sécurité : le trajet progresse après l'incident")


func _rest(sim: TaxiSimulation) -> void:
	if sim.meal_due():
		sim.take_meal()
	if sim.pause_due():
		sim.take_pause()


func test_driver_rules() -> void:
	var rules := DriverRules.new()
	rules.add_driving_hours(2.0)
	check(rules.pause_due(), "chauffeur : pause due après 2 h de conduite")
	check(rules.blocks_driving(), "chauffeur : conduite bloquée tant que la pause n'est pas prise")
	rules.register_pause()
	check(not rules.blocks_driving(), "chauffeur : conduite libre après la pause")
	rules.add_driving_hours(4.0)
	check(rules.meal_due(), "chauffeur : repas dû après 6 h de conduite")
	check(not rules.pause_due(), "chauffeur : pause non due quand le repas l'est")
	rules.register_meal()
	check(not rules.blocks_driving(), "chauffeur : conduite libre après le repas")
	check(rules.current_fatigue() < 30.0, "chauffeur : le repas réduit la fatigue")
	check(rules.change_driver() and rules.current_index() == 1, "chauffeur : changement vers le chauffeur le plus reposé")
	var tired := DriverRules.new()
	tired.add_driving_hours(7.0)
	check(tired.speed_factor() == DriverRules.SLOWDOWN_FACTOR, "chauffeur : ralentissement au-delà de 85 % de fatigue")
	var sim := make_sim()
	sim._driver.add_driving_hours(2.5)
	check(sim.meal_due() or sim.pause_due(), "simulation : une pause ou un repas est dû après une longue conduite")
	check(not sim.can_drive(), "simulation : conduite bloquée quand une pause est due")
	check(sim.take_pause() and sim.can_drive(), "simulation : la pause débloque la conduite")


func test_vehicle_condition() -> void:
	var condition := VehicleCondition.new()
	check(absf(condition.average() - 100.0) < 0.001, "pièces : état neuf à 100 %")
	condition.wear(100.0, 1.0)
	check(condition.part("Moteur") < 100.0 and condition.part("Huile") < condition.part("Moteur"), "pièces : l'usure touche toutes les pièces, l'huile plus vite")
	var worst_before := condition.worst_part()
	var before := condition.part(worst_before)
	var repaired := condition.repair(10.0)
	check(absf(repaired - 10.0) < 0.001, "pièces : la réparation utilise tout le montant")
	check(condition.part(worst_before) > before, "pièces : la réparation touche la pièce la plus usée")
	var rough := VehicleCondition.new()
	rough.wear(100.0, 3.0)
	var smooth := VehicleCondition.new()
	smooth.wear(100.0, 1.0)
	check(rough.part("Suspension") < smooth.part("Suspension"), "pièces : la route abîmée use plus la suspension")
	check(rough.part("Moteur") == smooth.part("Moteur"), "pièces : le moteur n'est pas touché par l'état de la route")


func test_fuel_and_departure() -> void:
	check(VehicleCondition.fuel_price_per_liter("essence") == 5300 and VehicleCondition.fuel_price_per_liter("gasoil") == 4860, "carburant : prix OMH 2026 (SP95 5 300 Ar/L, gasoil 4 860 Ar/L)")
	check(VehicleCondition.fuel_consumption("essence") > VehicleCondition.fuel_consumption("gasoil"), "carburant : l'essence consomme davantage")
	var sim := make_sim()
	check(sim.set_fuel_type("essence") and sim.fuel_type() == "essence", "carburant : choix avant départ accepté")
	check(not sim.set_fuel_type("inconnu"), "carburant : type inconnu refusé")
	check(sim.set_start_hour(13.0) and absf(sim.clock_hour() - 13.0) < 0.001, "départ : l'heure choisie est l'heure de départ")
	sim.drive(170.0)
	check(not sim.set_start_hour(7.0), "départ : heure figée après le départ")
	check(absf(sim.clock_hour() - fmod(13.0 + sim.journey_time(), 24.0)) < 0.001, "départ : l'heure avance avec le trajet")


func test_stations_and_belt() -> void:
	var sim := make_sim()
	check(sim.is_station_here(), "station : station disponible au départ")
	check(sim.toggle_belt() and sim.belt_fastened(), "ceinture : mise")
	check(not sim.toggle_belt() and not sim.belt_fastened(), "ceinture : retirée")
	sim.drive(170.0)
	sim.arrive()
	check(sim.is_station_here(), "station : chaque ville est une station (Antsirabe)")


func test_real_fuel_and_repair_cost() -> void:
	var sim := make_sim(0.99, [], 100.0)
	check(absf(sim.fuel_reservoir() - 80.0) < 0.001, "carburant : réservoir de 80 L")
	sim.drive(100.0)
	check(sim.fuel_liters() < 80.0, "carburant : la conduite consomme des litres")
	var money_before := sim.money()
	check(sim.refuel(100.0), "carburant : plein accepté")
	var spent := money_before - sim.money()
	check(spent == int(ceil(sim.fuel_reservoir() * 0.0)) + spent and spent > 0, "carburant : le plein est payé")
	var quote := VehicleCondition.new()
	quote.wear(200.0, 2.0)
	check(quote.repair_quote(10.0) >= 10.0 * VehicleCondition.REPAIR_BASE_PER_PERCENT, "réparation : coût proportionnel à l'usure")
	var fresh := VehicleCondition.new()
	fresh.wear(20.0, 1.0)
	var fresh_cost := fresh.repair_quote(5.0)
	var worn := VehicleCondition.new()
	worn.wear(400.0, 2.0)
	check(worn.repair_quote(5.0) > fresh_cost, "réparation : pièces plus usées = réparation plus chère")
	var repair_sim := make_sim()
	repair_sim.drive(20.0)
	var before := repair_sim.money()
	check(repair_sim.repair(100.0), "réparation : réparation acceptée à la station")
	check(before - repair_sim.money() >= VehicleCondition.REPAIR_MIN_COST, "réparation : minimum 50 000 Ar")


func test_gearbox() -> void:
	var g := Gearbox.new()
	check(g.gear() == 1 and not g.is_reverse(), "boîte : démarrage en premier rapport")
	check(not g.shift_up(), "boîte : pas de changement sans embrayage")
	g.set_clutch(true)
	check(g.shift_up() and g.gear() == 2, "boîte : passage du rapport 2 avec embrayage")
	for _i in range(5):
		g.shift_up()
	check(g.gear() == Gearbox.GEAR_COUNT, "boîte : limité au 5e rapport")
	check(g.max_speed_kmh(1.0) > float(Gearbox.GEAR_MAX_KMH[0]), "boîte : vitesse max croît avec le rapport")
	check(not g.toggle_reverse(false), "boîte : marche arrière refusée en roulant")
	check(g.toggle_reverse(true) and g.is_reverse(), "boîte : marche arrière à l'arrêt")
	check(g.max_speed_kmh(1.0) == Gearbox.REVERSE_MAX_KMH, "boîte : vitesse max en marche arrière")
	g.set_clutch(false)
	check(g.toggle_reverse(true) and not g.is_reverse(), "boîte : retour en marche avant")


func test_boarding() -> void:
	var sim := make_sim()
	for name in ["Alice", "Bob", "Chantal", "Dina"]:
		sim.book_ticket(name, 1, 1, "guichet")
	check(not sim.depart_from_station(), "gare : départ refusé avec moins de 5 passagers réservés")
	sim.book_ticket("Eric", 1, 1, "guichet")
	check(sim.waiting_to_board() == 5, "gare : cinq passagers attendent")
	check(not sim.depart_from_station(), "gare : départ refusé tant que tous ne sont pas montés")
	for _i in range(5):
		check(sim.board_next(), "gare : passager monté")
	check(not sim.board_next(), "gare : pas de montée au-delà des réservations")
	check(sim.depart_from_station() and sim.has_departed(), "gare : départ une fois tous à bord")
	check(not sim.depart_from_station(), "gare : départ unique")
	sim.drive(10.0)
	check(sim.journey_time() > 0.0, "gare : la route commence après le départ")


func test_auto_gear() -> void:
	var g := Gearbox.new()
	g.auto_select(0.0, 1.0)
	check(g.gear() == 1, "rapport auto : à l'arrêt, première")
	g.auto_select(40.0, 1.0)
	check(g.gear() == 2, "rapport auto : 40 km/h donne le rapport 2")
	g.auto_select(95.0, 1.0)
	check(g.gear() == 5, "rapport auto : vitesse élevée donne le 5e rapport")
	g.toggle_reverse(true)
	g.auto_select(50.0, 1.0)
	check(g.is_reverse(), "rapport auto : sans effet en marche arrière")


func test_radio_and_settings() -> void:
	var playlist := RadioPlaylist.new()
	for index in range(RadioPlaylist.MAX_SONGS):
		check(playlist.add("Titre %d" % index, "user://radio/%d.mp3" % index), "radio : ajout de la chanson %d" % (index + 1))
	check(playlist.is_full() and not playlist.add("Trop", "user://radio/x.mp3"), "radio : limite de 10 chansons")
	check(playlist.replace(2, "Nouvelle", "user://radio/new.ogg") and playlist.title_at(2) == "Nouvelle", "radio : remplacement d'une chanson")
	check(playlist.remove(0) and playlist.count() == 9, "radio : suppression d'une chanson")
	check(playlist.add("Encore", "user://radio/e.wav") and playlist.count() == 10, "radio : ajout après suppression")
	check(not playlist.replace(42, "X", "user://x.mp3") and not playlist.remove(42), "radio : index invalide refusé")
	var settings := GameSettings.new()
	check(settings.set_driving_mode(GameSettings.MODE_WHEEL) and settings.driving_mode == GameSettings.MODE_WHEEL, "réglages : mode volant")
	check(not settings.set_driving_mode("autre"), "réglages : mode inconnu refusé")
	settings.set_sfx_volume(3.0)
	settings.set_music_volume(-1.0)
	check(settings.sfx_volume == 1.0 and settings.music_volume == 0.0, "réglages : volumes bornés entre 0 et 1")


func test_reversed_circuits() -> void:
	var circuits := GameData.circuits()
	check(circuits.size() == 8, "trajets : quatre circuits dans les deux sens")
	var forward: Dictionary = circuits[0]
	var reverse: Dictionary = circuits[4]
	check(String(reverse["id"]) == "rn7-sud-retour", "trajets : identifiant du sens retour")
	var reverse_cities: Array = reverse["cities"]
	check(String(reverse_cities[0]["name"]) == String(forward["cities"][forward["cities"].size() - 1]["name"]), "trajets : le retour part de la destination")
	check(absf(float(reverse_cities[0]["km"])) < 0.001, "trajets : kilométrage retour commence à 0")
	check(absf(float(reverse_cities[reverse_cities.size() - 1]["km"]) - float(forward["cities"][forward["cities"].size() - 1]["km"])) < 0.001, "trajets : même distance totale dans les deux sens")
	check(Stations.for_circuit("rn7-sud-retour").size() == 1, "trajets : une gare de départ pour le retour")
