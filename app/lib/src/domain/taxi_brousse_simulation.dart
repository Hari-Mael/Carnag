import 'dart:math';

import 'circuit_catalog.dart';
import 'models.dart';
import 'random_source.dart';

class TaxiBrousseSimulation {
  TaxiBrousseSimulation({
    required List<RouteCircuit> circuits,
    required VehicleModel vehicle,
    required RandomSource random,
    List<TrafficVehicle> roadTraffic = const <TrafficVehicle>[],
    double initialFuelLevel = gaugeMax,
    this.onLog,
    this.onGameOver,
    this.onJourneyCompleted,
  })  : _circuits = List.unmodifiable(circuits),
        _roadTraffic = List.unmodifiable(roadTraffic),
        _random = random,
        _vehicle = vehicle {
    if (circuits.isEmpty) {
      throw ArgumentError.value(circuits, 'circuits', 'Il faut au moins un circuit.');
    }
    selectCircuit(_circuits.first.id);
    _fuelLevel = initialFuelLevel;
  }

  static const int startingAriary = 500000;
  static const int controlFeeAriary = 25000;
  static const int cooperativeQueueFeeAriary = 15000;
  static const int fuelPricePerPercentAriary = 1500;
  static const int repairPricePerPercentAriary = 2000;
  static const double gaugeMax = 100;
  static const double arrivalToleranceKm = 0.01;
  static const double defaultAverageSpeedKmh = 50;
  static const double repairSpeedPercentPerHour = 25;
  static const double repairRecoveryPercent = 30;
  static const double breakdownHealthThreshold = 60;
  static const double breakdownChance = 0.25;
  static const int maxBookingDaysAhead = 30;
  static const double rainProbability = 0.2;
  static const double fogProbability = 0.3;

  final void Function(String message)? onLog;
  final void Function()? onGameOver;
  final void Function()? onJourneyCompleted;
  final List<RouteCircuit> _circuits;
  final List<TrafficVehicle> _roadTraffic;
  final RandomSource _random;
  final List<Reservation> _reservations = [];

  VehicleModel _vehicle;
  late RouteCircuit _activeCircuit;
  late List<Weather> _segmentWeather;
  int _currentStep = 0;
  double _segmentProgressKm = 0;
  int _currentAriary = startingAriary;
  double _fuelLevel = gaugeMax;
  double _vehicleHealth = gaugeMax;
  double _totalJourneyTimeHours = 0;
  bool _isUnderRepair = false;
  double _repairTimeRemainingHours = 0;
  bool _isGameOver = false;

  List<RouteCircuit> get circuits => _circuits;
  List<TrafficVehicle> get roadTraffic => _roadTraffic;
  VehicleModel get vehicle => _vehicle;
  int get maxPassengerCapacity => _vehicle.capacity;
  RouteCircuit get activeCircuit => _activeCircuit;
  List<City> get cities => _activeCircuit.cities;
  List<Reservation> get reservations => List.unmodifiable(_reservations);
  int get currentStep => _currentStep;
  int get currentAriary => _currentAriary;
  double get fuelLevel => _fuelLevel;
  double get vehicleHealth => _vehicleHealth;
  double get totalJourneyTimeHours => _totalJourneyTimeHours;
  bool get isUnderRepair => _isUnderRepair;
  double get repairTimeRemainingHours => _repairTimeRemainingHours;
  bool get isGameOver => _isGameOver;
  bool get isJourneyCompleted => _currentStep >= cities.length - 1;
  double get segmentProgressKm => _segmentProgressKm;

  Weather get currentWeather => isJourneyCompleted ? Weather.clear : _segmentWeather[_currentStep];

  double get segmentLengthKm => isJourneyCompleted
      ? 0.0
      : cities[_currentStep + 1].distanceFromStartKm - cities[_currentStep].distanceFromStartKm;

  double get remainingKmToNextCity =>
      isJourneyCompleted ? 0.0 : max(0.0, segmentLengthKm - _segmentProgressKm);

  double get progressFraction {
    final totalKm = cities.last.distanceFromStartKm;
    if (totalKm <= 0) {
      return 0;
    }
    return _clamp((cities[_currentStep].distanceFromStartKm + _segmentProgressKm) / totalKm, 0, 1);
  }

  bool selectCircuit(String circuitId) {
    final matches = _circuits.where((circuit) => circuit.id == circuitId).toList();
    if (matches.isEmpty) {
      _log('Circuit introuvable : $circuitId');
      return false;
    }
    _activeCircuit = matches.first;
    _segmentWeather = [
      for (var segment = 0; segment < _activeCircuit.cities.length - 1; segment++) _drawWeather(),
    ];
    _currentStep = 0;
    _segmentProgressKm = 0;
    _currentAriary = startingAriary;
    _fuelLevel = gaugeMax;
    _vehicleHealth = gaugeMax;
    _totalJourneyTimeHours = 0;
    _isUnderRepair = false;
    _repairTimeRemainingHours = 0;
    _isGameOver = false;
    _reservations.clear();
    _log(
      'Circuit : ${_activeCircuit.name} | Départ : ${_activeCircuit.departureStation} | Arrivée : ${_activeCircuit.arrivalStation}',
    );
    _log('Météo du tronçon 1 : ${_segmentWeather.first.label}.');
    logStatus();
    return true;
  }

  bool selectVehicle(VehicleModel vehicle) {
    if (_isGameOver || _currentStep != 0 || _reservations.isNotEmpty) {
      _log('Tsy azo ovaina ny fiara rehefa nanomboka ny dia.');
      return false;
    }
    _vehicle = vehicle;
    _log('Fiara voafidy : ${vehicle.name} (${vehicle.capacity} toerana).');
    return true;
  }

  bool bookTicket({
    required String passengerName,
    required int daysBeforeDeparture,
    required int destinationIndex,
    required TicketPurchaseMethod purchaseMethod,
  }) {
    if (_isGameOver) {
      _log('Famandrihana tsy azo atao rehefa vita ny lalao.');
      return false;
    }
    if (passengerName.trim().isEmpty) {
      _log('Anarana mpandeha tsy mety.');
      return false;
    }
    if (daysBeforeDeparture < 1 || daysBeforeDeparture > maxBookingDaysAhead) {
      _log('La famandrihana dia azo atao 1 ka hatramin\'ny $maxBookingDaysAhead andro mialoha.');
      return false;
    }
    if (destinationIndex <= _currentStep || destinationIndex >= cities.length) {
      _log('Toerana fidirana tsy mety.');
      return false;
    }
    if (_reservations.length >= _vehicle.capacity) {
      _log('Feno ny fiara.');
      return false;
    }

    final price = cities[destinationIndex].ticketPriceAriary - cities[_currentStep].ticketPriceAriary;
    _reservations.add(
      Reservation(
        passengerName: passengerName.trim(),
        daysInAdvance: daysBeforeDeparture,
        pricePaidAriary: price,
        destinationIndex: destinationIndex,
        purchaseMethod: purchaseMethod,
      ),
    );
    _currentAriary += price;
    _log(
      'Voasoratra : ${passengerName.trim()}, $price Ar, ${purchaseMethod.label}, arrivée à ${cities[destinationIndex].name}.',
    );
    return true;
  }

  void drive(double distanceKm) {
    if (_isGameOver || _isUnderRepair || distanceKm <= 0 || isJourneyCompleted) {
      return;
    }

    final kmDriven = min(distanceKm, remainingKmToNextCity);
    if (kmDriven <= 0) {
      return;
    }

    final condition = cities[_currentStep].conditionToNext;
    final weather = currentWeather;
    _fuelLevel = _clamp(
      _fuelLevel - kmDriven * 0.05 * _fuelMultiplier(condition) * _vehicle.fuelFactor * weather.fuelFactor,
      0,
      gaugeMax,
    );
    _vehicleHealth = _clamp(
      _vehicleHealth - kmDriven * 0.02 * _damageMultiplier(condition),
      0,
      gaugeMax,
    );
    _totalJourneyTimeHours += kmDriven / _effectiveSpeedKmh;
    _segmentProgressKm += kmDriven;

    _simulateRoadTrafficEncounter();
    _checkMechanicalBreakdown();

    if (_fuelLevel <= 0 || _vehicleHealth <= 0) {
      _isGameOver = true;
      _log('Game Over !');
      onGameOver?.call();
    }
  }

  bool refuel(double percent) {
    if (_isGameOver || _isUnderRepair || percent <= 0) {
      return false;
    }
    final amount = min(percent, gaugeMax - _fuelLevel);
    final cost = (amount * fuelPricePerPercentAriary).ceil();
    if (amount <= 0 || cost > _currentAriary) {
      _log('Tsy azo atao ny fameno solika.');
      return false;
    }
    _fuelLevel = _clamp(_fuelLevel + amount, 0, gaugeMax);
    _currentAriary -= cost;
    _log('Solika nampiana : ${amount.toStringAsFixed(1)} % ($cost Ar).');
    return true;
  }

  bool repairVehicle(double percent) {
    if (_isGameOver || _isUnderRepair || percent <= 0) {
      return false;
    }
    final amount = min(percent, gaugeMax - _vehicleHealth);
    final cost = (amount * repairPricePerPercentAriary).ceil();
    if (amount <= 0 || cost > _currentAriary) {
      _log('Tsy azo atao ny fanamboarana.');
      return false;
    }
    _vehicleHealth = _clamp(_vehicleHealth + amount, 0, gaugeMax);
    _currentAriary -= cost;
    _totalJourneyTimeHours += amount / repairSpeedPercentPerHour;
    _log('Fanamboarana : ${amount.toStringAsFixed(1)} % ($cost Ar).');
    return true;
  }

  void takeMealBreak() {
    if (_isGameOver) {
      return;
    }
    final duration = _random.range(1.0, 1.5);
    _totalJourneyTimeHours += duration;
    _log('Fiantsorohana sakafo : ${duration.toStringAsFixed(1)} h.');
  }

  void takeOvernightStop() {
    if (_isGameOver) {
      return;
    }
    final duration = _random.range(9.0, 14.0);
    _totalJourneyTimeHours += duration;
    _log('Fijanonana alina : ${duration.toStringAsFixed(1)} h.');
  }

  void advanceRepairTime(double hoursElapsed) {
    if (!_isUnderRepair || hoursElapsed <= 0) {
      return;
    }
    _repairTimeRemainingHours -= hoursElapsed;
    _totalJourneyTimeHours += hoursElapsed;
    if (_repairTimeRemainingHours <= 0) {
      _resolveRepair();
    }
  }

  bool arriveAtCity() {
    if (_isGameOver || _isUnderRepair || isJourneyCompleted) {
      return false;
    }
    if (remainingKmToNextCity > arrivalToleranceKm) {
      _log('Tsy mbola tonga : ${remainingKmToNextCity.toStringAsFixed(1)} km no tsy mbola lany.');
      return false;
    }

    _currentStep++;
    _segmentProgressKm = 0;
    final arrived = cities[_currentStep];

    final alightingCount = _reservations.where((reservation) => reservation.destinationIndex == _currentStep).length;
    _reservations.removeWhere((reservation) => reservation.destinationIndex == _currentStep);
    if (alightingCount > 0) {
      _log('$alightingCount passager(s) nidina any ${arrived.name}.');
    }

    if (arrived.hasControlFee) {
      _currentAriary -= controlFeeAriary;
    }
    if (arrived.hasCooperativeQueueFee) {
      _currentAriary -= cooperativeQueueFeeAriary;
    }
    if (!isJourneyCompleted) {
      takeMealBreak();
    }
    if (arrived.isOvernightStop) {
      takeOvernightStop();
    }

    _log('Tonga tao amin\'ny ${arrived.name} (${arrived.region.label}). Fotoana rehetra : ${_totalJourneyTimeHours.toStringAsFixed(1)} h.');
    if (!isJourneyCompleted) {
      _log('Météo du tronçon ${_currentStep + 1} : ${currentWeather.label}.');
    }
    logStatus();
    if (isJourneyCompleted) {
      onJourneyCompleted?.call();
    }
    return true;
  }

  void logStatus() {
    _log(
      'Circuit : ${_activeCircuit.name} | Ariary : $_currentAriary | Solika : ${_fuelLevel.toStringAsFixed(1)} % | Fiara : ${_vehicleHealth.toStringAsFixed(1)} % | Mpandeha : ${_reservations.length}/${_vehicle.capacity}',
    );
  }

  Weather _drawWeather() {
    final roll = _random.next();
    if (roll < rainProbability) {
      return Weather.rain;
    }
    if (roll < rainProbability + fogProbability) {
      return Weather.fog;
    }
    return Weather.clear;
  }

  void _simulateRoadTrafficEncounter() {
    if (_roadTraffic.isEmpty) {
      return;
    }
    final index = min(_roadTraffic.length - 1, _random.range(0, _roadTraffic.length.toDouble()).floor());
    final encountered = _roadTraffic[index];
    _totalJourneyTimeHours += encountered.type.delayHours;
    _log(
      'Croisement : ${encountered.name} (${encountered.type.label}) roule à ${encountered.speedKmh.toStringAsFixed(0)} km/h ; retard ${encountered.type.delayHours.toStringAsFixed(2)} h.',
    );
  }

  void _checkMechanicalBreakdown() {
    if (_isGameOver) {
      return;
    }
    final chance = min(1.0, breakdownChance * currentWeather.breakdownFactor);
    if (_vehicleHealth < breakdownHealthThreshold && _random.next() < chance) {
      _repairTimeRemainingHours = _random.range(3.0, 24.0);
      _isUnderRepair = true;
      _log('Simba ny fiara ! Fotoana fanamboarana : ${_repairTimeRemainingHours.toStringAsFixed(1)} h.');
    }
  }

  void _resolveRepair() {
    _isUnderRepair = false;
    _repairTimeRemainingHours = 0;
    _vehicleHealth = _clamp(_vehicleHealth + repairRecoveryPercent, 0, gaugeMax);
    _log('Vita ny fanamboarana ; afaka mandeha indray ny fiara.');
  }

  double get _segmentAverageSpeedKmh {
    final durationHours = cities[_currentStep + 1].durationFromStartHours -
        cities[_currentStep].durationFromStartHours;
    final lengthKm = segmentLengthKm;
    return durationHours > 0 && lengthKm > 0 ? lengthKm / durationHours : defaultAverageSpeedKmh;
  }

  double get _effectiveSpeedKmh =>
      _segmentAverageSpeedKmh * _vehicle.speedFactor * currentWeather.speedFactor;

  static double _damageMultiplier(RoadCondition condition) => switch (condition) {
        RoadCondition.bumpy => 1.4,
        RoadCondition.potholes => 2.8,
        RoadCondition.muddy => 2.2,
        RoadCondition.tarmac => 0.5,
      };

  static double _fuelMultiplier(RoadCondition condition) => switch (condition) {
        RoadCondition.bumpy => 1.2,
        RoadCondition.potholes => 1.5,
        RoadCondition.muddy => 2.0,
        RoadCondition.tarmac => 1.0,
      };

  static double _clamp(double value, double minValue, double maxValue) =>
      value < minValue ? minValue : (value > maxValue ? maxValue : value);

  void _log(String message) => onLog?.call(message);
}
