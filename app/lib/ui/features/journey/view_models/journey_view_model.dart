import 'package:carnag/src/domain/circuit_catalog.dart';
import 'package:carnag/src/domain/models.dart';
import 'package:carnag/src/domain/random_source.dart';
import 'package:carnag/src/domain/taxi_brousse_simulation.dart';
import 'package:flutter/foundation.dart';

class JourneyViewModel extends ChangeNotifier {
  JourneyViewModel({RandomSource? random}) {
    _simulation = TaxiBrousseSimulation(
      circuits: buildCircuitCatalog(),
      maxPassengerCapacity: defaultPassengerCapacity,
      roadTraffic: buildRoadTraffic(),
      random: random ?? SystemRandomSource(),
      onLog: _addMessage,
      onGameOver: notifyListeners,
      onJourneyCompleted: notifyListeners,
    );
  }

  late final TaxiBrousseSimulation _simulation;
  final List<String> _messages = [];

  List<RouteCircuit> get circuits => _simulation.circuits;
  String get activeCircuitId => _simulation.activeCircuit.id;
  List<String> get messages => List.unmodifiable(_messages);
  List<Reservation> get reservations => _simulation.reservations;
  int get maxPassengerCapacity => _simulation.maxPassengerCapacity;
  String get vehicleModel => vehicleModelLabel;
  double get remainingKmToNextCity => _simulation.remainingKmToNextCity;
  int get currentAriary => _simulation.currentAriary;
  double get fuelLevel => _simulation.fuelLevel;
  double get vehicleHealth => _simulation.vehicleHealth;
  double get totalJourneyTimeHours => _simulation.totalJourneyTimeHours;
  bool get isUnderRepair => _simulation.isUnderRepair;
  double get repairTimeRemainingHours => _simulation.repairTimeRemainingHours;
  bool get isGameOver => _simulation.isGameOver;
  bool get isJourneyCompleted => _simulation.isJourneyCompleted;
  bool get canAct => !_simulation.isGameOver && !_simulation.isJourneyCompleted;

  String get currentCityName => _simulation.cities[_simulation.currentStep].name;
  String get currentRegionLabel => _simulation.cities[_simulation.currentStep].region.label;

  String get nextCityName => _simulation.isJourneyCompleted
      ? 'Terminus'
      : _simulation.cities[_simulation.currentStep + 1].name;

  String get nextRoadConditionLabel => _simulation.isJourneyCompleted
      ? '-'
      : _simulation.cities[_simulation.currentStep].conditionToNext.label;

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
