using System.Collections.Generic;
using System.Linq;
using UnityEngine;

public enum RoadCondition { Tarmac, Bumpy, Potholes, Muddy }

public enum RegionMadagascar
{
    Analamanga, Vakinankaratra, AmoronIMania, HauteMatsiatra, Ihorombe, AtsimoAndrefana,
    Atsinanana, Analanjirofo, AtsimoAtsinanana, Vatovavy, Fitovinany,
    Boeny, Sofia, Betsiboka, Melaky,
    Diana, Sava,
    AlaotraMangoro, Anosy, Androy, Menabe, Bongolava, Itasy
}

public enum TrafficVehicleType { Sprinter, SemiRemorque, SUV4x4, ZebuCart }

public enum TicketPurchaseMethod { GuichetStation, EnLigneMobileMoney, AuupresDuCar }

[System.Serializable]
public struct TrafficVehicle
{
    public string vehicleName;
    public TrafficVehicleType vehicleType;
    public float currentSpeed;
}

[System.Serializable]
public struct City
{
    public string cityName;
    public RegionMadagascar region;
    public float distanceFromStart;
    public RoadCondition conditionToNextCity;
    public bool hasPajakBarazy;
    public bool hasTaxiBrousseCooperativeQueue;
    public bool isOvernightStopover;
    public float estimatedTravelDurationHours;
    public long ticketPriceAriary;
}

[System.Serializable]
public struct ReservationInfo
{
    public string passengerName;
    public int daysInAdvance;
    public TicketPurchaseMethod purchaseMethod;
    public bool isConfirmed;
    public long ticketPricePaidAriary;
    public int destinationCityIndex;
}

// Madagascar ne dispose pas d'une gare routiere unique: chaque axe national part
// d'une gare dediee a Antananarivo (source: madacamp.com/Taxi-brousse, mada360.mg).
//   - RN7 (Sud/Sud-Ouest)      -> Fasan'ny Karana
//   - RN2 (Est, vers Toamasina) -> Ampasampito
//   - RN4 (Nord, vers Mahajanga) -> Ambodivona
// Un circuit encapsule donc sa propre gare de depart et sa propre liste de villes,
// au lieu d'un unique cityList global partage par tout le jeu.
[System.Serializable]
public class RouteCircuit
{
    public string circuitId;
    public string circuitName;
    public string roadNumber;
    public string departureStationName;
    public string departureStationDistrict;
    public string arrivalStationName;
    public List<City> cities;
}

public class MadagascarTaxiBrousseGame : MonoBehaviour
{
    [Header("Vehicle Specifications (Cooperative Standard)")]
    public string vehicleModel = "Mercedes-Benz Sprinter (Car 9 places à 18 places)";
    public int maxPassengerCapacity = 18;
    public List<string> cooperativeFleetTypes = new List<string> { "Mercedes Sprinter", "Mazda TCT", "Hyundai County", "Renault Master" };

    public List<TrafficVehicle> activeRoadTraffic = new List<TrafficVehicle>
    {
        new TrafficVehicle { vehicleName = "Sprinter Cotrans", vehicleType = TrafficVehicleType.Sprinter, currentSpeed = 70f },
        new TrafficVehicle { vehicleName = "Camion Semi-Remorque", vehicleType = TrafficVehicleType.SemiRemorque, currentSpeed = 40f },
        new TrafficVehicle { vehicleName = "4x4 Fanjakana", vehicleType = TrafficVehicleType.SUV4x4, currentSpeed = 85f },
        new TrafficVehicle { vehicleName = "Sarety Omby", vehicleType = TrafficVehicleType.ZebuCart, currentSpeed = 5f }
    };

    public List<RouteCircuit> availableCircuits = new List<RouteCircuit>
    {
        new RouteCircuit
        {
            circuitId = "rn7-sud",
            circuitName = "RN7 (Antananarivo - Toliara)",
            roadNumber = "RN7",
            departureStationName = "Fasan'ny Karana",
            departureStationDistrict = "Sud (Andoharanofotsy)",
            arrivalStationName = "Gare routière de Toliara",
            cities = new List<City>
            {
                new City { cityName = "Antananarivo", region = RegionMadagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 0f, ticketPriceAriary = 0L },
                new City { cityName = "Antsirabe", region = RegionMadagascar.Vakinankaratra, distanceFromStart = 170f, conditionToNextCity = RoadCondition.Bumpy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 3.5f, ticketPriceAriary = 25000L },
                new City { cityName = "Ambositra", region = RegionMadagascar.AmoronIMania, distanceFromStart = 250f, conditionToNextCity = RoadCondition.Potholes, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = false, isOvernightStopover = false, estimatedTravelDurationHours = 5.5f, ticketPriceAriary = 40000L },
                new City { cityName = "Fianarantsoa", region = RegionMadagascar.HauteMatsiatra, distanceFromStart = 410f, conditionToNextCity = RoadCondition.Muddy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 9.0f, ticketPriceAriary = 60000L },
                new City { cityName = "Ihosy", region = RegionMadagascar.Ihorombe, distanceFromStart = 600f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = false, isOvernightStopover = false, estimatedTravelDurationHours = 13.5f, ticketPriceAriary = 90000L },
                new City { cityName = "Toliara", region = RegionMadagascar.AtsimoAndrefana, distanceFromStart = 900f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 18.0f, ticketPriceAriary = 100000L }
            }
        },
        new RouteCircuit
        {
            circuitId = "rn2-est",
            circuitName = "RN2 (Antananarivo - Toamasina)",
            roadNumber = "RN2",
            departureStationName = "Ampasampito",
            departureStationDistrict = "Est",
            arrivalStationName = "Gare routière de Toamasina",
            cities = new List<City>
            {
                new City { cityName = "Antananarivo", region = RegionMadagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 0f, ticketPriceAriary = 0L },
                new City { cityName = "Moramanga", region = RegionMadagascar.AlaotraMangoro, distanceFromStart = 110f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 2.5f, ticketPriceAriary = 10000L },
                new City { cityName = "Brickaville", region = RegionMadagascar.Atsinanana, distanceFromStart = 280f, conditionToNextCity = RoadCondition.Bumpy, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = false, isOvernightStopover = false, estimatedTravelDurationHours = 5.0f, ticketPriceAriary = 18000L },
                new City { cityName = "Toamasina", region = RegionMadagascar.Atsinanana, distanceFromStart = 369f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 7.0f, ticketPriceAriary = 25000L }
            }
        },
        new RouteCircuit
        {
            circuitId = "rn4-nord",
            circuitName = "RN4 (Antananarivo - Mahajanga)",
            roadNumber = "RN4",
            departureStationName = "Ambodivona",
            departureStationDistrict = "Nord",
            arrivalStationName = "Avenue du 14 Octobre 1960 (Mahajanga)",
            cities = new List<City>
            {
                new City { cityName = "Antananarivo", region = RegionMadagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 0f, ticketPriceAriary = 0L },
                new City { cityName = "Maevatanana", region = RegionMadagascar.Betsiboka, distanceFromStart = 330f, conditionToNextCity = RoadCondition.Bumpy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 6.0f, ticketPriceAriary = 35000L },
                new City { cityName = "Mahajanga", region = RegionMadagascar.Boeny, distanceFromStart = 570f, conditionToNextCity = RoadCondition.Potholes, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 11.0f, ticketPriceAriary = 65000L }
            }
        },
        // RN7 jusqu'a Ihosy puis bifurcation sur la RN13 (Ihosy -> Betroka -> Ambovombe -> Tolagnaro).
        // Depart de la meme gare que le circuit RN7 (Fasan'ny Karana dessert aussi Fort-Dauphin,
        // cf. icimadagascar.fr et mada360.mg). Trajet reel: au moins 3-4 jours, souvent 5-6
        // (voyagiste-madagascar.com, 2026), pour ~140 000-150 000 Ar / 20-35 USD. La RN13 est
        // en tres mauvais etat entre Ihosy et Ambovombe (non revetue, cf. Wikipedia RN13 /
        // lexpress.mg 2025), le troncon Ambovombe-Tolagnaro ayant ete bitume en 2025-2026
        // (lexpress.mg mai 2025). Les distances/duree par tronçon sont des estimations: aucune
        // source ne donne un decoupage precis km par km, seulement les bornes de bout en bout.
        new RouteCircuit
        {
            circuitId = "rn13-tolagnaro",
            circuitName = "RN7 / RN13 (Antananarivo - Fort-Dauphin / Tolagnaro)",
            roadNumber = "RN7 / RN13",
            departureStationName = "Fasan'ny Karana",
            departureStationDistrict = "Sud (Andoharanofotsy)",
            arrivalStationName = "Gare routière de Tolagnaro",
            cities = new List<City>
            {
                new City { cityName = "Antananarivo", region = RegionMadagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 0f, ticketPriceAriary = 0L },
                new City { cityName = "Fianarantsoa", region = RegionMadagascar.HauteMatsiatra, distanceFromStart = 410f, conditionToNextCity = RoadCondition.Muddy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 9.0f, ticketPriceAriary = 60000L },
                new City { cityName = "Ihosy", region = RegionMadagascar.Ihorombe, distanceFromStart = 600f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = true, estimatedTravelDurationHours = 13.5f, ticketPriceAriary = 90000L },
                new City { cityName = "Betroka", region = RegionMadagascar.Ihorombe, distanceFromStart = 718f, conditionToNextCity = RoadCondition.Potholes, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = true, estimatedTravelDurationHours = 18.0f, ticketPriceAriary = 115000L },
                new City { cityName = "Ambovombe", region = RegionMadagascar.Androy, distanceFromStart = 981f, conditionToNextCity = RoadCondition.Muddy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = true, estimatedTravelDurationHours = 27.0f, ticketPriceAriary = 135000L },
                new City { cityName = "Tolagnaro (Fort-Dauphin)", region = RegionMadagascar.Anosy, distanceFromStart = 1095f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 28.5f, ticketPriceAriary = 150000L }
            }
        }
    };

    public RouteCircuit ActiveCircuit { get; private set; }
    public List<City> cityList => ActiveCircuit.cities;
    public string routeName => ActiveCircuit.circuitName;
    public string departureStation => ActiveCircuit.departureStationName;

    public long currentAriary = 500000L;
    public float fuelLevel = 100f;
    public float vehicleHealth = 100f;
    public float totalJourneyTimeHours = 0f;
    public bool isUnderRepair = false;
    public float repairTimeRemainingHours = 0f;
    public bool isGameOver = false;

    public List<ReservationInfo> passengerReservations = new List<ReservationInfo>();

    public int passengerCount => passengerReservations.Count;

    private int currentStep = 0;
    private const long StartingAriary = 500000L;
    private const long ControlFeeAriary = 25000L;
    private const long CooperativeQueueFeeAriary = 15000L;

    void Start()
    {
        SelectCircuit(availableCircuits[0].circuitId);
    }

    public bool SelectCircuit(string circuitId)
    {
        RouteCircuit circuit = availableCircuits.FirstOrDefault(c => c.circuitId == circuitId);
        if (circuit == null)
        {
            Debug.LogWarning($"Circuit tsy fantatra: {circuitId}");
            return false;
        }

        ActiveCircuit = circuit;
        currentStep = 0;
        currentAriary = StartingAriary;
        fuelLevel = 100f;
        vehicleHealth = 100f;
        totalJourneyTimeHours = 0f;
        isUnderRepair = false;
        repairTimeRemainingHours = 0f;
        isGameOver = false;
        passengerReservations.Clear();

        Debug.Log($"Circuit: {circuit.circuitName} ({circuit.roadNumber}) | Gare: {circuit.departureStationName}, {circuit.departureStationDistrict} | Vehicle: {vehicleModel} | Capacity: {maxPassengerCapacity}");
        DisplayStatus();
        return true;
    }

    public bool BookTicket(string passengerName, int daysBeforeDeparture, TicketPurchaseMethod method, int destinationCityIndex)
    {
        if (string.IsNullOrWhiteSpace(passengerName))
        {
            Debug.LogWarning("Anarana mpandeha tsy mety.");
            return false;
        }

        if (daysBeforeDeparture < 1 || daysBeforeDeparture > 30)
        {
            Debug.Log("Ny famandrihana dia azo atao manomboka 1 andro ka hatramin'ny 30 andro mialoha ny dia.");
            return false;
        }

        if (destinationCityIndex <= currentStep || destinationCityIndex >= cityList.Count)
        {
            Debug.LogWarning("Toerana fidirana tsy mety.");
            return false;
        }

        if (passengerReservations.Count >= maxPassengerCapacity)
        {
            Debug.Log("Feno ny toerana ao anaty fiara!");
            return false;
        }

        long ticketPrice = cityList[destinationCityIndex].ticketPriceAriary - cityList[currentStep].ticketPriceAriary;

        ReservationInfo newRes = new ReservationInfo
        {
            passengerName = passengerName,
            daysInAdvance = daysBeforeDeparture,
            purchaseMethod = method,
            isConfirmed = true,
            ticketPricePaidAriary = ticketPrice,
            destinationCityIndex = destinationCityIndex
        };
        passengerReservations.Add(newRes);
        currentAriary += ticketPrice;
        Debug.Log($"Voasoratra soa aman-tsara ny anaran'i {passengerName} (Fandrosoana: {daysBeforeDeparture} andro mialoha, Vidiny: {ticketPrice} Ar).");
        return true;
    }

    public void Drive(float distanceDelta)
    {
        if (isGameOver || isUnderRepair || distanceDelta <= 0f || currentStep >= cityList.Count - 1)
        {
            return;
        }

        City targetCity = cityList[currentStep + 1];
        float damageMultiplier = 1f;
        float fuelConsumptionMultiplier = 1f;

        switch (targetCity.conditionToNextCity)
        {
            case RoadCondition.Bumpy:
                damageMultiplier = 1.4f;
                fuelConsumptionMultiplier = 1.2f;
                break;
            case RoadCondition.Potholes:
                damageMultiplier = 2.8f;
                fuelConsumptionMultiplier = 1.5f;
                break;
            case RoadCondition.Muddy:
                damageMultiplier = 2.2f;
                fuelConsumptionMultiplier = 2.0f;
                break;
            case RoadCondition.Tarmac:
            default:
                damageMultiplier = 0.5f;
                fuelConsumptionMultiplier = 1.0f;
                break;
        }

        fuelLevel = Mathf.Clamp(fuelLevel - distanceDelta * 0.05f * fuelConsumptionMultiplier, 0f, 100f);
        vehicleHealth = Mathf.Clamp(vehicleHealth - distanceDelta * 0.02f * damageMultiplier, 0f, 100f);
        totalJourneyTimeHours += (distanceDelta / 50f);

        if (targetCity.hasPajakBarazy)
        {
            currentAriary -= ControlFeeAriary;
        }

        SimulateRoadTrafficEncounters();
        CheckMechanicalBreakdown();

        if (fuelLevel <= 0f || vehicleHealth <= 0f)
        {
            isGameOver = true;
            Debug.LogError("Game Over!");
        }
    }

    public void TakeMealBreak()
    {
        float breakDuration = Random.Range(1.0f, 1.5f);
        totalJourneyTimeHours += breakDuration;
        Debug.Log($"Fiantsorohana sakafo mandritra ny {breakDuration:F1} ora eny an-dalana.");
    }

    public void TakeOvernightStop()
    {
        float stopDuration = Random.Range(9.0f, 14.0f);
        totalJourneyTimeHours += stopDuration;
        Debug.Log($"Fijanonana alina noho ny fahasarotan'ny lalana ({stopDuration:F1} ora).");
    }

    public void CheckMechanicalBreakdown()
    {
        if (vehicleHealth < 60f && Random.value < 0.25f)
        {
            float repairDuration = Random.Range(3.0f, 24.0f);
            isUnderRepair = true;
            repairTimeRemainingHours = repairDuration;
            totalJourneyTimeHours += repairDuration;
            Debug.LogError($"Simba ny fiara! Fotoana ilaina amin'ny fanamboarana azy: {repairDuration:F1} ora.");
        }
    }

    public void AdvanceRepairTime(float hoursElapsed)
    {
        if (!isUnderRepair || hoursElapsed <= 0f)
        {
            return;
        }

        repairTimeRemainingHours -= hoursElapsed;
        totalJourneyTimeHours += hoursElapsed;

        if (repairTimeRemainingHours <= 0f)
        {
            ResolveRepair();
        }
    }

    private void ResolveRepair()
    {
        isUnderRepair = false;
        repairTimeRemainingHours = 0f;
        vehicleHealth = Mathf.Clamp(vehicleHealth + 30f, 0f, 100f);
        Debug.Log("Vita ny fanamboarana ny fiara ary afaka mandeha indray.");
    }

    public void SimulateRoadTrafficEncounters()
    {
        if (activeRoadTraffic.Count > 0)
        {
            int randomIndex = Random.Range(0, activeRoadTraffic.Count);
            TrafficVehicle encountered = activeRoadTraffic[randomIndex];
            Debug.Log($"Fifamoivoizana eny an-dalana: Nandalo ny {encountered.vehicleName} mandeha amin'ny hafainganam-pandeha {encountered.currentSpeed} km/h.");
        }
    }

    public void ArriveAtCity()
    {
        if (isGameOver || isUnderRepair || currentStep >= cityList.Count - 1)
        {
            return;
        }

        currentStep++;
        City arrived = cityList[currentStep];

        passengerReservations.RemoveAll(r => r.destinationCityIndex == currentStep);

        if (arrived.hasTaxiBrousseCooperativeQueue)
        {
            currentAriary -= CooperativeQueueFeeAriary;
        }

        if (currentStep < cityList.Count - 1)
        {
            TakeMealBreak();
        }

        if (arrived.isOvernightStopover)
        {
            TakeOvernightStop();
        }

        Debug.Log($"Arrived at {arrived.cityName}. Total journey time: {totalJourneyTimeHours:F1} hours.");
        DisplayStatus();
    }

    public void DisplayStatus()
    {
        Debug.Log($"Circuit: {ActiveCircuit.circuitName} | Ariary: {currentAriary} | Fuel: {fuelLevel}% | Health: {vehicleHealth}% | Passengers: {passengerCount} | Total Time: {totalJourneyTimeHours:F1}h");
    }
}
