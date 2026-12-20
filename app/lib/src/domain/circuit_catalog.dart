import 'models.dart';

List<VehicleModel> buildVehicleCatalog() {
  return const [
    VehicleModel(id: 'mercedes-sprinter', name: 'Mercedes Sprinter', capacity: 18, speedFactor: 1.0, fuelFactor: 1.0),
    VehicleModel(id: 'mazda-tct', name: 'Mazda TCT', capacity: 15, speedFactor: 1.0, fuelFactor: 0.95),
    VehicleModel(id: 'hyundai-county', name: 'Hyundai County', capacity: 18, speedFactor: 0.9, fuelFactor: 1.2),
    VehicleModel(id: 'renault-master', name: 'Renault Master', capacity: 9, speedFactor: 1.05, fuelFactor: 0.9),
  ];
}

City _city({
  required String name,
  required RegionMadagascar region,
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
    region: region,
    distanceFromStartKm: km,
    durationFromStartHours: hours,
    ticketPriceAriary: price,
    conditionToNext: condition,
    hasControlFee: control,
    hasCooperativeQueueFee: cooperative,
    isOvernightStop: overnight,
  );
}

List<TrafficVehicle> buildRoadTraffic() {
  return const [
    TrafficVehicle(name: 'Sprinter Cotrans', type: TrafficVehicleType.sprinter, speedKmh: 70),
    TrafficVehicle(name: 'Camion Semi-Remorque', type: TrafficVehicleType.semiRemorque, speedKmh: 40),
    TrafficVehicle(name: '4x4 Fanjakana', type: TrafficVehicleType.suv4x4, speedKmh: 85),
    TrafficVehicle(name: 'Sarety Omby', type: TrafficVehicleType.zebuCart, speedKmh: 5),
  ];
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
        _city(name: 'Antananarivo', region: RegionMadagascar.analamanga, km: 0, hours: 0, price: 0, condition: RoadCondition.tarmac, cooperative: true),
        _city(name: 'Antsirabe', region: RegionMadagascar.vakinankaratra, km: 170, hours: 3.5, price: 25000, condition: RoadCondition.bumpy, control: true, cooperative: true),
        _city(name: 'Ambositra', region: RegionMadagascar.amoronIMania, km: 250, hours: 5.5, price: 40000, condition: RoadCondition.potholes),
        _city(name: 'Fianarantsoa', region: RegionMadagascar.hauteMatsiatra, km: 410, hours: 9, price: 60000, condition: RoadCondition.muddy, control: true, cooperative: true),
        _city(name: 'Ihosy', region: RegionMadagascar.ihorombe, km: 600, hours: 13.5, price: 90000, condition: RoadCondition.tarmac, control: true),
        _city(name: 'Toliara', region: RegionMadagascar.atsimoAndrefana, km: 900, hours: 18, price: 100000, condition: RoadCondition.tarmac, cooperative: true),
      ],
    ),
    RouteCircuit(
      id: 'rn2-est',
      name: 'RN2 (Antananarivo - Toamasina)',
      roadNumber: 'RN2',
      departureStation: 'Ampasampito, Est',
      arrivalStation: 'Gare routière de Toamasina',
      cities: [
        _city(name: 'Antananarivo', region: RegionMadagascar.analamanga, km: 0, hours: 0, price: 0, condition: RoadCondition.tarmac, cooperative: true),
        _city(name: 'Moramanga', region: RegionMadagascar.alaotraMangoro, km: 110, hours: 2.5, price: 10000, condition: RoadCondition.tarmac, control: true, cooperative: true),
        _city(name: 'Brickaville', region: RegionMadagascar.atsinanana, km: 280, hours: 5, price: 18000, condition: RoadCondition.bumpy),
        _city(name: 'Toamasina', region: RegionMadagascar.atsinanana, km: 369, hours: 7, price: 25000, condition: RoadCondition.tarmac, control: true, cooperative: true),
      ],
    ),
    RouteCircuit(
      id: 'rn4-nord',
      name: 'RN4 (Antananarivo - Mahajanga)',
      roadNumber: 'RN4',
      departureStation: 'Ambodivona, Nord',
      arrivalStation: 'Avenue du 14 Octobre 1960 (Mahajanga)',
      cities: [
        _city(name: 'Antananarivo', region: RegionMadagascar.analamanga, km: 0, hours: 0, price: 0, condition: RoadCondition.tarmac, cooperative: true),
        _city(name: 'Maevatanana', region: RegionMadagascar.betsiboka, km: 330, hours: 6, price: 35000, condition: RoadCondition.bumpy, control: true, cooperative: true),
        _city(name: 'Mahajanga', region: RegionMadagascar.boeny, km: 570, hours: 11, price: 65000, condition: RoadCondition.potholes, control: true, cooperative: true),
      ],
    ),
    RouteCircuit(
      id: 'rn13-tolagnaro',
      name: 'RN7 / RN13 (Antananarivo - Tolagnaro)',
      roadNumber: 'RN7 / RN13',
      departureStation: 'Fasan\'ny Karana, Sud (Andoharanofotsy)',
      arrivalStation: 'Gare routière de Tolagnaro',
      cities: [
        _city(name: 'Antananarivo', region: RegionMadagascar.analamanga, km: 0, hours: 0, price: 0, condition: RoadCondition.tarmac, cooperative: true),
        _city(name: 'Fianarantsoa', region: RegionMadagascar.hauteMatsiatra, km: 410, hours: 9, price: 60000, condition: RoadCondition.muddy, control: true, cooperative: true),
        _city(name: 'Ihosy', region: RegionMadagascar.ihorombe, km: 600, hours: 13.5, price: 90000, condition: RoadCondition.tarmac, control: true, cooperative: true, overnight: true),
        _city(name: 'Betroka', region: RegionMadagascar.ihorombe, km: 718, hours: 18, price: 115000, condition: RoadCondition.potholes, control: true, cooperative: true, overnight: true),
        _city(name: 'Ambovombe', region: RegionMadagascar.androy, km: 981, hours: 27, price: 135000, condition: RoadCondition.muddy, control: true, cooperative: true, overnight: true),
        _city(name: 'Tolagnaro (Fort-Dauphin)', region: RegionMadagascar.anosy, km: 1095, hours: 28.5, price: 150000, condition: RoadCondition.tarmac, control: true, cooperative: true),
      ],
    ),
  ];
}
