enum RoadCondition { tarmac, bumpy, potholes, muddy }

class City {
  const City({
    required this.name,
    required this.distanceFromStartKm,
    required this.durationFromStartHours,
    required this.ticketPriceAriary,
    required this.conditionToNext,
    required this.hasControlFee,
    required this.hasCooperativeQueueFee,
    required this.isOvernightStop,
  });

  final String name;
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
  });

  final String passengerName;
  final int daysInAdvance;
  final int pricePaidAriary;
  final int destinationIndex;
}
