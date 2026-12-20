enum RoadCondition {
  tarmac('Goudron'),
  bumpy('Route cahoteuse'),
  potholes('Nids-de-poule'),
  muddy('Boue');

  const RoadCondition(this.label);
  final String label;
}

enum Weather {
  clear('Ciel dégagé', 1.0, 1.0, 1.0),
  rain('Pluie', 0.8, 1.1, 1.2),
  fog('Brouillard', 0.7, 1.05, 1.0);

  const Weather(this.label, this.speedFactor, this.fuelFactor, this.breakdownFactor);

  final String label;
  final double speedFactor;
  final double fuelFactor;
  final double breakdownFactor;
}

enum RegionMadagascar {
  analamanga('Analamanga'),
  vakinankaratra('Vakinankaratra'),
  amoronIMania('Amoron\'i Mania'),
  hauteMatsiatra('Haute Matsiatra'),
  ihorombe('Ihorombe'),
  atsimoAndrefana('Atsimo-Andrefana'),
  atsinanana('Atsinanana'),
  analanjirofo('Analanjirofo'),
  atsimoAtsinanana('Atsimo-Atsinanana'),
  vatovavy('Vatovavy'),
  fitovinany('Fitovinany'),
  boeny('Boeny'),
  sofia('Sofia'),
  betsiboka('Betsiboka'),
  melaky('Melaky'),
  diana('Diana'),
  sava('Sava'),
  alaotraMangoro('Alaotra-Mangoro'),
  anosy('Anosy'),
  androy('Androy'),
  menabe('Menabe'),
  bongolava('Bongolava'),
  itasy('Itasy');

  const RegionMadagascar(this.label);
  final String label;
}

enum TrafficVehicleType {
  sprinter('Sprinter', 0.05),
  semiRemorque('Camion semi-remorque', 0.1),
  suv4x4('4x4', 0.0),
  zebuCart('Charrette à zébu', 0.25);

  const TrafficVehicleType(this.label, this.delayHours);

  final String label;
  final double delayHours;
}

enum TicketPurchaseMethod {
  guichetStation('Guichet de la gare'),
  enLigneMobileMoney('Mobile Money en ligne'),
  aupresDuCar('Auprès du car');

  const TicketPurchaseMethod(this.label);
  final String label;
}

class TrafficVehicle {
  const TrafficVehicle({
    required this.name,
    required this.type,
    required this.speedKmh,
  });

  final String name;
  final TrafficVehicleType type;
  final double speedKmh;
}

class VehicleModel {
  const VehicleModel({
    required this.id,
    required this.name,
    required this.capacity,
    required this.speedFactor,
    required this.fuelFactor,
  });

  final String id;
  final String name;
  final int capacity;
  final double speedFactor;
  final double fuelFactor;
}

class City {
  const City({
    required this.name,
    required this.region,
    required this.distanceFromStartKm,
    required this.durationFromStartHours,
    required this.ticketPriceAriary,
    required this.conditionToNext,
    required this.hasControlFee,
    required this.hasCooperativeQueueFee,
    required this.isOvernightStop,
  });

  final String name;
  final RegionMadagascar region;
  final double distanceFromStartKm;
  final double durationFromStartHours;
  final int ticketPriceAriary;
  final RoadCondition conditionToNext;
  final bool hasControlFee;
  final bool hasCooperativeQueueFee;
  final bool isOvernightStop;
}

class RouteCircuit {
  const RouteCircuit({
    required this.id,
    required this.name,
    required this.roadNumber,
    required this.departureStation,
    required this.arrivalStation,
    required this.cities,
  });

  final String id;
  final String name;
  final String roadNumber;
  final String departureStation;
  final String arrivalStation;
  final List<City> cities;
}

class Reservation {
  const Reservation({
    required this.passengerName,
    required this.daysInAdvance,
    required this.pricePaidAriary,
    required this.destinationIndex,
    required this.purchaseMethod,
  });

  final String passengerName;
  final int daysInAdvance;
  final int pricePaidAriary;
  final int destinationIndex;
  final TicketPurchaseMethod purchaseMethod;
}
