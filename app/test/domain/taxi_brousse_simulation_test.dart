import 'package:carnag/src/domain/circuit_catalog.dart';
import 'package:carnag/src/domain/models.dart';
import 'package:carnag/src/domain/random_source.dart';
import 'package:carnag/src/domain/taxi_brousse_simulation.dart';
import 'package:flutter_test/flutter_test.dart';

class FixedRandomSource implements RandomSource {
  @override
  double range(double min, double max) => min;

  @override
  double next() => 0.99;
}

TaxiBrousseSimulation createSimulation({
  int capacity = defaultPassengerCapacity,
  double initialFuelLevel = 100,
  void Function()? onGameOver,
  void Function()? onJourneyCompleted,
  void Function(String message)? onLog,
}) {
  return TaxiBrousseSimulation(
    circuits: buildCircuitCatalog(),
    maxPassengerCapacity: capacity,
    roadTraffic: buildRoadTraffic(),
    random: FixedRandomSource(),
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
      final simulation = createSimulation(capacity: 1);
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
      final simulation = createSimulation(onLog: messages.add);
      simulation.drive(50);
      expect(messages.any((message) => message.contains('Croisement : Sprinter Cotrans')), isTrue);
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
    });
  });
}
