import 'package:carnag/src/domain/circuit_catalog.dart';
import 'package:carnag/src/domain/models.dart';
import 'package:carnag/src/domain/random_source.dart';
import 'package:carnag/src/domain/taxi_brousse_simulation.dart';
import 'package:flutter_test/flutter_test.dart';

class FixedRandomSource implements RandomSource {
  FixedRandomSource({this.nextValue = 0.99});

  final double nextValue;

  @override
  double range(double min, double max) => min;

  @override
  double next() => nextValue;
}

const VehicleModel testVehicle = VehicleModel(
  id: 'test',
  name: 'Véhicule test',
  capacity: 18,
  speedFactor: 1.0,
  fuelFactor: 1.0,
);

TaxiBrousseSimulation createSimulation({
  VehicleModel vehicle = testVehicle,
  RandomSource? random,
  List<TrafficVehicle> roadTraffic = const <TrafficVehicle>[],
  double initialFuelLevel = 100,
  void Function()? onGameOver,
  void Function()? onJourneyCompleted,
  void Function(String message)? onLog,
}) {
  return TaxiBrousseSimulation(
    circuits: buildCircuitCatalog(),
    vehicle: vehicle,
    roadTraffic: roadTraffic,
    random: random ?? FixedRandomSource(),
    initialFuelLevel: initialFuelLevel,
    onGameOver: onGameOver,
    onJourneyCompleted: onJourneyCompleted,
    onLog: onLog,
  );
}

void book(
  TaxiBrousseSimulation simulation, {
  required String name,
  required int destinationIndex,
  int days = 1,
  TicketPurchaseMethod method = TicketPurchaseMethod.guichetStation,
}) {
  simulation.bookTicket(
    passengerName: name,
    daysBeforeDeparture: days,
    destinationIndex: destinationIndex,
    purchaseMethod: method,
  );
}

void main() {
  group('Catalogue', () {
    test('contient quatre circuits et le terminus RN7 est Toliara', () {
      final circuits = buildCircuitCatalog();
      expect(circuits, hasLength(4));
      expect(circuits.first.cities.last.name, 'Toliara');
    });

    test('chaque ville a une région connue', () {
      final antsirabe = buildCircuitCatalog().first.cities[1];
      expect(antsirabe.region, RegionMadagascar.vakinankaratra);
      expect(antsirabe.region.label, 'Vakinankaratra');
      final tolagnaro = buildCircuitCatalog().last.cities.last;
      expect(tolagnaro.region, RegionMadagascar.anosy);
    });

    test('le trafic routier contient quatre véhicules', () {
      expect(buildRoadTraffic(), hasLength(4));
    });

    test('quatre véhicules coopératifs avec capacité et paramètres', () {
      final vehicles = buildVehicleCatalog();
      expect(vehicles, hasLength(4));
      expect(vehicles.map((vehicle) => vehicle.capacity), containsAll([9, 15, 18]));
    });
  });

  group('Progression', () {
    test('arrivée refusée sans avoir roulé', () {
      final simulation = createSimulation();
      expect(simulation.arriveAtCity(), isFalse);
      expect(simulation.currentStep, 0);
    });

    test('arrivée refusée avant la fin du segment', () {
      final simulation = createSimulation();
      simulation.drive(100);
      expect(simulation.segmentProgressKm, closeTo(100, 0.001));
      expect(simulation.arriveAtCity(), isFalse);
    });

    test('la conduite est plafonnée à la distance restante', () {
      final simulation = createSimulation();
      simulation.drive(1000);
      expect(simulation.segmentProgressKm, closeTo(170, 0.001));
      expect(simulation.remainingKmToNextCity, closeTo(0, 0.001));
      expect(simulation.arriveAtCity(), isTrue);
      expect(simulation.segmentProgressKm, 0);
    });

    test('une distance nulle ou négative est ignorée', () {
      final simulation = createSimulation();
      final fuelBefore = simulation.fuelLevel;
      final timeBefore = simulation.totalJourneyTimeHours;
      simulation.drive(0);
      simulation.drive(-5);
      expect(simulation.fuelLevel, fuelBefore);
      expect(simulation.totalJourneyTimeHours, timeBefore);
    });

    test('la conduite consomme carburant et temps', () {
      final simulation = createSimulation();
      simulation.drive(50);
      expect(simulation.fuelLevel, lessThan(100));
      expect(simulation.totalJourneyTimeHours, greaterThan(0));
    });

    test('la progression globale augmente avec la distance', () {
      final simulation = createSimulation();
      expect(simulation.progressFraction, 0);
      simulation.drive(1000);
      simulation.arriveAtCity();
      expect(simulation.progressFraction, closeTo(170 / 900, 0.001));
    });
  });

  group('Météo par tronçon', () {
    test('ciel dégagé par défaut, pluie quand le tirage est bas', () {
      final clear = createSimulation();
      expect(clear.currentWeather, Weather.clear);
      final rainy = createSimulation(random: FixedRandomSource(nextValue: 0.1));
      expect(rainy.currentWeather, Weather.rain);
    });

    test('la pluie consomme plus de carburant et ralentit le trajet', () {
      final clear = createSimulation();
      final rainy = createSimulation(random: FixedRandomSource(nextValue: 0.1));
      clear.drive(50);
      rainy.drive(50);
      expect(rainy.fuelLevel, lessThan(clear.fuelLevel));
      expect(rainy.totalJourneyTimeHours, greaterThan(clear.totalJourneyTimeHours));
    });

    test('la météo est journalisée à chaque tronçon', () {
      final messages = <String>[];
      final simulation = createSimulation(onLog: messages.add);
      simulation.drive(1000);
      simulation.arriveAtCity();
      expect(messages.any((message) => message.startsWith('Météo du tronçon 2')), isTrue);
    });
  });

  group('Véhicules', () {
    test('le choix du véhicule fixe la capacité', () {
      final simulation = createSimulation(vehicle: testVehicle);
      final renault = buildVehicleCatalog().firstWhere((vehicle) => vehicle.capacity == 9);
      expect(simulation.selectVehicle(renault), isTrue);
      expect(simulation.maxPassengerCapacity, 9);
      for (var index = 0; index < 10; index++) {
        book(simulation, name: 'P$index', destinationIndex: 1);
      }
      expect(simulation.reservations, hasLength(9));
    });

    test('le véhicule ne change plus après le départ', () {
      final simulation = createSimulation();
      simulation.drive(10);
      expect(simulation.selectVehicle(buildVehicleCatalog().first), isFalse);
    });
  });

  group('Économie et réservations', () {
    test('réservation refusée au même arrêt et acceptée plus loin', () {
      final simulation = createSimulation();
      expect(
        simulation.bookTicket(
          passengerName: 'Test',
          daysBeforeDeparture: 2,
          destinationIndex: 0,
          purchaseMethod: TicketPurchaseMethod.guichetStation,
        ),
        isFalse,
      );
      expect(
        simulation.bookTicket(
          passengerName: 'Test',
          daysBeforeDeparture: 2,
          destinationIndex: 2,
          purchaseMethod: TicketPurchaseMethod.enLigneMobileMoney,
        ),
        isTrue,
      );
      expect(simulation.currentAriary, TaxiBrousseSimulation.startingAriary + 40000);
      expect(simulation.reservations.single.purchaseMethod, TicketPurchaseMethod.enLigneMobileMoney);
    });

    test('capacité atteinte : réservation refusée', () {
      final simulation = createSimulation(
        vehicle: const VehicleModel(id: 'petit', name: 'Petit', capacity: 1, speedFactor: 1, fuelFactor: 1),
      );
      book(simulation, name: 'A', destinationIndex: 1);
      book(simulation, name: 'B', destinationIndex: 1);
      expect(simulation.reservations, hasLength(1));
    });

    test('à l\'arrivée : passager descendu et frais payés', () {
      final simulation = createSimulation();
      book(simulation, name: 'A', destinationIndex: 1);
      simulation.drive(170);
      expect(simulation.arriveAtCity(), isTrue);
      expect(simulation.reservations, isEmpty);
      expect(simulation.currentAriary, 500000 + 25000 - 25000 - 15000);
    });

    test('plein complet possible avec les fonds disponibles', () {
      final simulation = createSimulation(initialFuelLevel: 10);
      book(simulation, name: 'A', destinationIndex: 1);
      expect(simulation.refuel(100), isTrue);
      expect(simulation.fuelLevel, 100);
    });
  });

  group('Rencontres sur la route', () {
    test('une conduite produit un croisement journalisé', () {
      final messages = <String>[];
      final simulation = createSimulation(
        roadTraffic: buildRoadTraffic(),
        onLog: messages.add,
      );
      simulation.drive(50);
      expect(messages.any((message) => message.contains('Croisement : Sprinter Cotrans')), isTrue);
    });

    test('un croisement ajoute son retard au temps de trajet', () {
      final withTraffic = createSimulation(roadTraffic: buildRoadTraffic());
      final withoutTraffic = createSimulation();
      withTraffic.drive(50);
      withoutTraffic.drive(50);
      expect(
        withTraffic.totalJourneyTimeHours - withoutTraffic.totalJourneyTimeHours,
        closeTo(TrafficVehicleType.sprinter.delayHours, 0.0001),
      );
    });
  });

  group('Fin de partie', () {
    test('panne sèche : Game Over et notification', () {
      var gameOverCount = 0;
      final simulation = createSimulation(
        initialFuelLevel: 1,
        onGameOver: () => gameOverCount++,
      );
      simulation.drive(100);
      expect(simulation.isGameOver, isTrue);
      expect(gameOverCount, 1);
      expect(simulation.refuel(10), isFalse);
    });

    test('trajet complet : Toliara atteint, notification unique', () {
      var completedCount = 0;
      final simulation = createSimulation(onJourneyCompleted: () => completedCount++);
      var guard = 0;
      while (!simulation.isJourneyCompleted && !simulation.isGameOver && guard < 100) {
        simulation.refuel(100);
        simulation.drive(1000);
        simulation.arriveAtCity();
        guard++;
      }
      expect(simulation.isJourneyCompleted, isTrue);
      expect(simulation.isGameOver, isFalse);
      expect(completedCount, 1);
      expect(simulation.progressFraction, closeTo(1, 0.0001));
    });
  });
}
