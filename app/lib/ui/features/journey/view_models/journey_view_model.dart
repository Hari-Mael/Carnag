import 'package:carnag/src/domain/circuit_catalog.dart';
import 'package:carnag/src/domain/models.dart';
import 'package:carnag/src/domain/random_source.dart';
import 'package:carnag/src/domain/taxi_brousse_simulation.dart';
import 'package:flutter/foundation.dart';

typedef RouteStop = ({String name, String region, bool reached, bool current});

class JourneyViewModel extends ChangeNotifier {
  JourneyViewModel({RandomSource? random}) {
    _simulation = TaxiBrousseSimulation(
      circuits: buildCircuitCatalog(),
      vehicle: _vehicles.first,
      roadTraffic: buildRoadTraffic(),
      random: random ?? SystemRandomSource(),
      onLog: _addMessage,
      onGameOver: notifyListeners,
      onJourneyCompleted: notifyListeners,
    );
  }

  final List<VehicleModel> _vehicles = buildVehicleCatalog();
  late final TaxiBrousseSimulation _simulation;
  final List<String> _messages = [];

  List<RouteCircuit> get circuits => _simulation.circuits;
  List<VehicleModel> get vehicles => _vehicles;
  String get activeCircuitId => _simulation.activeCircuit.id;
  String get activeVehicleId => _simulation.vehicle.id;
  List<String> get messages => List.unmodifiable(_messages);
  List<Reservation> get reservations => _simulation.reservations;
  int get maxPassengerCapacity => _simulation.maxPassengerCapacity;
  String get vehicleName => _simulation.vehicle.name;
  double get remainingKmToNextCity => _simulation.remainingKmToNextCity;
  double get progressFraction => _simulation.progressFraction;
  int get currentAriary => _simulation.currentAriary;
  double get fuelLevel => _simulation.fuelLevel;
  double get vehicleHealth => _simulation.vehicleHealth;
  double get totalJourneyTimeHours => _simulation.totalJourneyTimeHours;
  bool get isUnderRepair => _simulation.isUnderRepair;
  double get repairTimeRemainingHours => _simulation.repairTimeRemainingHours;
  bool get isGameOver => _simulation.isGameOver;
  bool get isJourneyCompleted => _simulation.isJourneyCompleted;
  bool get canAct => !_simulation.isGameOver && !_simulation.isJourneyCompleted;
  bool get canChangeVehicle => canAct && _simulation.currentStep == 0 && _simulation.reservations.isEmpty;

  String get currentCityName => _simulation.cities[_simulation.currentStep].name;
  String get currentRegionLabel => _simulation.cities[_simulation.currentStep].region.label;
  String get currentWeatherLabel => _simulation.currentWeather.label;

  String get nextCityName => _simulation.isJourneyCompleted
      ? 'Terminus'
      : _simulation.cities[_simulation.currentStep + 1].name;

  String get nextRoadConditionLabel => _simulation.isJourneyCompleted
      ? '-'
      : _simulation.cities[_simulation.currentStep].conditionToNext.label;

  List<RouteStop> get routeStops {
    final cities = _simulation.cities;
    final current = _simulation.currentStep;
    return [
      for (var index = 0; index < cities.length; index++)
        (
          name: cities[index].name,
          region: cities[index].region.label,
          reached: index < current,
          current: index == current,
        ),
    ];
  }

  List<({int index, String name})> get destinationOptions {
    final cities = _simulation.cities;
    return [
      for (var index = _simulation.currentStep + 1; index < cities.length; index++)
        (index: index, name: cities[index].name),
    ];
  }

  String reservationLabel(Reservation reservation) {
    final destination = _simulation.cities[reservation.destinationIndex].name;
    return '${reservation.passengerName} → $destination (${reservation.purchaseMethod.label}, ${reservation.pricePaidAriary} Ar)';
  }

  void selectCircuit(String circuitId) {
    _messages.clear();
    _simulation.selectCircuit(circuitId);
    notifyListeners();
  }

  void selectVehicle(String vehicleId) {
    final matches = _vehicles.where((vehicle) => vehicle.id == vehicleId).toList();
    if (matches.isNotEmpty) {
      _simulation.selectVehicle(matches.first);
    }
    notifyListeners();
  }

  void drive(double distanceKm) {
    _simulation.drive(distanceKm);
    notifyListeners();
  }

  bool arrive() {
    final arrived = _simulation.arriveAtCity();
    notifyListeners();
    return arrived;
  }

  void refuel(double percent) {
    _simulation.refuel(percent);
    notifyListeners();
  }

  void repair(double percent) {
    _simulation.repairVehicle(percent);
    notifyListeners();
  }

  bool bookTicket({
    required String passengerName,
    required int daysBeforeDeparture,
    required int destinationIndex,
    required TicketPurchaseMethod purchaseMethod,
  }) {
    final booked = _simulation.bookTicket(
      passengerName: passengerName,
      daysBeforeDeparture: daysBeforeDeparture,
      destinationIndex: destinationIndex,
      purchaseMethod: purchaseMethod,
    );
    notifyListeners();
    return booked;
  }

  void _addMessage(String message) {
    _messages.insert(0, message);
    if (_messages.length > 50) {
      _messages.removeLast();
    }
    notifyListeners();
  }
}
