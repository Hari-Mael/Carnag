extends SceneTree

var _passes: int = 0
var _failures: int = 0


func _init() -> void:
	test_catalogue()
	test_progression()
	test_weather()
	test_vehicles()
	test_bookings()
	test_traffic()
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


func make_sim(roll: float = 0.99, traffic: Array = [], fuel: float = 100.0, vehicle: Dictionary = {}) -> TaxiSimulation:
	var chosen := vehicle
	if chosen.is_empty():
		chosen = {"id": "test", "name": "Véhicule test", "capacity": 18, "speed": 1.0, "fuel": 1.0}
	return TaxiSimulation.new(GameData.circuits(), chosen, FakeRng.new(roll), traffic, fuel)


func test_catalogue() -> void:
	var circuits := GameData.circuits()
	check(circuits.size() == 4, "catalogue : quatre circuits")
	var rn7_cities: Array = circuits[0]["cities"]
	check(String(rn7_cities[rn7_cities.size() - 1]["name"]) == "Toliara", "catalogue : terminus RN7 Toliara")
	check(String(rn7_cities[1]["region"]) == "Vakinankaratra", "catalogue : région d'Antsirabe")
	check(GameData.vehicles().size() == 4, "catalogue : quatre véhicules")
	check(GameData.road_traffic().size() == 4, "catalogue : quatre véhicules de trafic")


func test_progression() -> void:
	var sim := make_sim()
	check(not sim.arrive(), "progression : arrivée refusée sans avoir roulé")
	sim.drive(100.0)
	check(not sim.arrive(), "progression : arrivée refusée avant 170 km")
	sim.drive(1000.0)
	check(absf(sim.remaining_km()) < 0.001, "progression : distance restante nulle après conduite plafonnée")
	check(sim.arrive(), "progression : arrivée à Antsirabe")
	check(absf(sim.progress_fraction() - 170.0 / 900.0) < 0.001, "progression : fraction globale 170/900")
	var fuel_before := sim.fuel()
	sim.drive(0.0)
	sim.drive(-5.0)
	check(sim.fuel() == fuel_before, "progression : distance nulle ou négative ignorée")


func test_weather() -> void:
	var clear := make_sim(0.99)
	var rain := make_sim(0.1)
	check(String(clear.current_weather()["id"]) == "clear", "météo : ciel dégagé par défaut")
	check(String(rain.current_weather()["id"]) == "rain", "météo : pluie quand le tirage est bas")
	clear.drive(50.0)
	rain.drive(50.0)
	check(rain.fuel() < clear.fuel(), "météo : la pluie consomme davantage")
	check(rain.journey_time() > clear.journey_time(), "météo : la pluie ralentit le trajet")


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
	after.drive(10.0)
	check(not after.select_vehicle(GameData.vehicles()[0]), "véhicule : changement refusé après départ")


func test_bookings() -> void:
	var sim := make_sim()
	check(not sim.book_ticket("Test", 2, 0, "guichet"), "réservation : refusée au même arrêt")
	check(sim.book_ticket("Test", 2, 2, "mobile"), "réservation : acceptée vers Ambositra")
	check(sim.money() == GameData.STARTING_ARIARY + 40000, "réservation : encaissement du billet")
	sim.drive(170.0)
	sim.arrive()
	check(sim.reservations().size() == 1, "réservation : passager toujours à bord avant sa destination")
	check(sim.money() == GameData.STARTING_ARIARY + 40000 - 25000 - 15000, "réservation : frais de contrôle et de file payés à Antsirabe")
	sim.drive(80.0)
	sim.arrive()
	check(sim.reservations().is_empty(), "réservation : passager descendu à Ambositra")
	var low := make_sim(0.99, [], 10.0)
	low.book_ticket("A", 1, 1, "guichet")
	check(low.refuel(100.0), "réservation : plein possible avec les fonds")
	check(absf(low.fuel() - 100.0) < 0.001, "réservation : jauge au maximum après plein")


func test_traffic() -> void:
	var messages: Array = []
	var sim := make_sim(0.99, GameData.road_traffic())
	sim.log_message.connect(func(message: String) -> void: messages.append(message))
	sim.drive(50.0)
	var with_traffic := false
	for message in messages:
		if String(message).contains("Croisement : Sprinter Cotrans"):
			with_traffic = true
	check(with_traffic, "trafic : croisement journalisé")
	var plain := make_sim()
	plain.drive(50.0)
	check(absf(sim.journey_time() - plain.journey_time() - 0.05) < 0.0001, "trafic : retard du sprinter ajouté au temps")


func test_game_over() -> void:
	var sim := make_sim(0.99, [], 1.0)
	var count: Array = [0]
	sim.game_over.connect(func() -> void: count[0] += 1)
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
		sim.drive(1000.0)
		sim.arrive()
		guard += 1
	check(sim.is_journey_completed(), "trajet : Toliara atteint")
	check(not sim.is_game_over(), "trajet : pas de panne pendant le trajet complet")
	check(completed[0] == 1, "trajet : notification de fin unique")
	check(absf(sim.progress_fraction() - 1.0) < 0.0001, "trajet : progression à 100 %")
