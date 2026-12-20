import 'models.dart';

City _city({
  required String name,
  required double km,
  required double hours,
  required int price,
  required RoadCondition condition,
  bool control = false,
  bool cooperative = false,
  bool overnight = false,
}) {
  return City(
    name: name,
    distanceFromStartKm: km,
    durationFromStartHours: hours,
    ticketPriceAriary: price,
    conditionToNext: condition,
    hasControlFee: control,
    hasCooperativeQueueFee: cooperative,
    isOvernightStop: overnight,
  );
}

List<RouteCircuit> buildCircuitCatalog() {
  return [
    RouteCircuit(
      id: 'rn7-sud',
      name: 'RN7 (Antananarivo - Toliara)',
      roadNumber: 'RN7',
      departureStation: 'Fasan\'ny Karana, Sud (Andoharanofotsy)',
      arrivalStation: 'Gare routière de Toliara',
      cities: [
        _city(name: 'Antananarivo', km: 0, hours: 0, price: 0, condition: RoadCondition.tarmac, cooperative: true),
        _city(name: 'Antsirabe', km: 170, hours: 3.5, price: 25000, condition: RoadCondition.bumpy, control: true, cooperative: true),
        _city(name: 'Ambositra', km: 250, hours: 5.5, price: 40000, condition: RoadCondition.potholes),
        _city(name: 'Fianarantsoa', km: 410, hours: 9, price: 60000, condition: RoadCondition.muddy, control: true, cooperative: true),
        _city(name: 'Ihosy', km: 600, hours: 13.5, price: 90000, condition: RoadCondition.tarmac, control: true),
        _city(name: 'Toliara', km: 900, hours: 18, price: 100000, condition: RoadCondition.tarmac, cooperative: true),
      ],
    ),
    RouteCircuit(
      id: 'rn2-est',
      name: 'RN2 (Antananarivo - Toamasina)',
      roadNumber: 'RN2',
      departureStation: 'Ampasampito, Est',
      arrivalStation: 'Gare routière de Toamasina',
      cities: [
        _city(name: 'Antananarivo', km: 0, hours: 0, price: 0, condition: RoadCondition.tarmac, cooperative: true),
        _city(name: 'Moramanga', km: 110, hours: 2.5, price: 10000, condition: RoadCondition.tarmac, control: true, cooperative: true),
        _city(name: 'Brickaville', km: 280, hours: 5, price: 18000, condition: RoadCondition.bumpy),
        _city(name: 'Toamasina', km: 369, hours: 7, price: 25000, condition: RoadCondition.tarmac, control: true, cooperative: true),
      ],
    ),
    RouteCircuit(
      id: 'rn4-nord',
      name: 'RN4 (Antananarivo - Mahajanga)',
      roadNumber: 'RN4',
      departureStation: 'Ambodivona, Nord',
      arrivalStation: 'Avenue du 14 Octobre 1960 (Mahajanga)',
      cities: [
        _city(name: 'Antananarivo', km: 0, hours: 0, price: 0, condition: RoadCondition.tarmac, cooperative: true),
        _city(name: 'Maevatanana', km: 330, hours: 6, price: 35000, condition: RoadCondition.bumpy, control: true, cooperative: true),
        _city(name: 'Mahajanga', km: 570, hours: 11, price: 65000, condition: RoadCondition.potholes, control: true, cooperative: true),
      ],
    ),
    RouteCircuit(
      id: 'rn13-tolagnaro',
      name: 'RN7 / RN13 (Antananarivo - Tolagnaro)',
      roadNumber: 'RN7 / RN13',
      departureStation: 'Fasan\'ny Karana, Sud (Andoharanofotsy)',
      arrivalStation: 'Gare routière de Tolagnaro',
      cities: [
        _city(name: 'Antananarivo', km: 0, hours: 0, price: 0, condition: RoadCondition.tarmac, cooperative: true),
        _city(name: 'Fianarantsoa', km: 410, hours: 9, price: 60000, condition: RoadCondition.muddy, control: true, cooperative: true),
        _city(name: 'Ihosy', km: 600, hours: 13.5, price: 90000, condition: RoadCondition.tarmac, control: true, cooperative: true, overnight: true),
        _city(name: 'Betroka', km: 718, hours: 18, price: 115000, condition: RoadCondition.potholes, control: true, cooperative: true, overnight: true),
        _city(name: 'Ambovombe', km: 981, hours: 27, price: 135000, condition: RoadCondition.muddy, control: true, cooperative: true, overnight: true),
        _city(name: 'Tolagnaro (Fort-Dauphin)', km: 1095, hours: 28.5, price: 150000, condition: RoadCondition.tarmac, control: true, cooperative: true),
      ],
    ),
  ];
}
