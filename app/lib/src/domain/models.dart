enum RoadCondition {
  tarmac('Goudron'),
  bumpy('Route cahoteuse'),
  potholes('Nids-de-poule'),
  muddy('Boue');

  const RoadCondition(this.label);
  final String label;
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
  sprinter('Sprinter'),
  semiRemorque('Camion semi-remorque'),
  suv4x4('4x4'),
  zebuCart('Charrette à zébu');

  const TrafficVehicleType(this.label);
  final String label;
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
