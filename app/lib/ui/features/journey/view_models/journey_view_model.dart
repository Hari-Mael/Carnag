import 'package:carnag/src/domain/circuit_catalog.dart';
import 'package:carnag/src/domain/random_source.dart';
import 'package:carnag/src/domain/models.dart';
import 'package:carnag/src/domain/taxi_brousse_simulation.dart';
import 'package:flutter/foundation.dart';

class JourneyViewModel extends ChangeNotifier {
  JourneyViewModel({RandomSource? random}) {
    _simulation = TaxiBrousseSimulation(
      circuits: buildCircuitCatalog(),
      maxPassengerCapacity: 18,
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

  String get nextCityName => _simulation.isJourneyCompleted
      ? 'Terminus'
      : _simulation.cities[_simulation.currentStep + 1].name;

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

  void _addMessage(String message) {
    _messages.insert(0, message);
    if (_messages.length > 50) {
      _messages.removeLast();
    }
    notifyListeners();
  }
}
