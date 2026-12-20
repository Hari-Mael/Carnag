using System;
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

public enum TicketPurchaseMethod { GuichetStation, EnLigneMobileMoney, AupresDuCar }

public enum LogLevel { Info, Warning, Error }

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

public interface IRandomProvider
{
    float Range(float min, float max);
    float Value { get; }
}

public class SystemRandomProvider : IRandomProvider
{
    private readonly System.Random random;

    public SystemRandomProvider(int? seed = null)
    {
        random = seed.HasValue ? new System.Random(seed.Value) : new System.Random();
    }

    public float Range(float min, float max) => (float)(min + random.NextDouble() * (max - min));
    public float Value => (float)random.NextDouble();
}

public class TaxiBrousseSimulation
{
    private const long StartingAriary = 500000L;
    private const long ControlFeeAriary = 25000L;
    private const long CooperativeQueueFeeAriary = 15000L;
    private const long FuelPricePerPercentAriary = 1500L;
    private const long RepairPricePerPercentAriary = 2000L;
    private const float ArrivalToleranceKm = 0.01f;
    private const float DefaultAverageSpeedKmh = 50f;

    private readonly IRandomProvider random;
    private readonly int maxPassengerCapacity;
    private int currentStep;
    private float segmentProgressKm;

    public event Action<LogLevel, string> OnLog;

    public List<TrafficVehicle> RoadTraffic { get; set; } = new List<TrafficVehicle>();

    public List<RouteCircuit> AvailableCircuits { get; }
    public RouteCircuit ActiveCircuit { get; private set; }
    public List<City> CityList => ActiveCircuit.cities;

    public long CurrentAriary { get; private set; } = StartingAriary;
    public float FuelLevel { get; private set; } = 100f;
    public float VehicleHealth { get; private set; } = 100f;
    public float TotalJourneyTimeHours { get; private set; } = 0f;
    public bool IsUnderRepair { get; private set; } = false;
    public float RepairTimeRemainingHours { get; private set; } = 0f;
    public bool IsGameOver { get; private set; } = false;
    public event Action GameOver;
    public event Action JourneyCompleted;
    public List<ReservationInfo> PassengerReservations { get; } = new List<ReservationInfo>();
    public int PassengerCount => PassengerReservations.Count;
    public bool IsJourneyCompleted => currentStep >= CityList.Count - 1;
    public float SegmentLengthKm => IsJourneyCompleted ? 0f : CityList[currentStep + 1].distanceFromStart - CityList[currentStep].distanceFromStart;
    public float RemainingKmToNextCity => IsJourneyCompleted ? 0f : Math.Max(0f, SegmentLengthKm - segmentProgressKm);
    public float SegmentProgressKm => segmentProgressKm;

    private float SegmentAverageSpeedKmh
    {
        get
        {
            float segmentDurationHours = CityList[currentStep + 1].estimatedTravelDurationHours - CityList[currentStep].estimatedTravelDurationHours;
            float segmentLengthKm = SegmentLengthKm;
            return segmentDurationHours > 0f && segmentLengthKm > 0f ? segmentLengthKm / segmentDurationHours : DefaultAverageSpeedKmh;
        }
    }

    public TaxiBrousseSimulation(List<RouteCircuit> availableCircuits, int maxPassengerCapacity, IRandomProvider randomProvider = null)
    {
        AvailableCircuits = availableCircuits ?? throw new ArgumentNullException(nameof(availableCircuits));
        if (AvailableCircuits.Count == 0)
        {
            throw new ArgumentException("Il faut au moins un circuit disponible.", nameof(availableCircuits));
        }

        this.maxPassengerCapacity = maxPassengerCapacity;
        random = randomProvider ?? new SystemRandomProvider();
        SelectCircuit(AvailableCircuits[0].circuitId);
    }

    private void Log(LogLevel level, string message) => OnLog?.Invoke(level, message);

    public bool SelectCircuit(string circuitId)
    {
        RouteCircuit circuit = AvailableCircuits.FirstOrDefault(c => c.circuitId == circuitId);
        if (circuit == null)
        {
            Log(LogLevel.Warning, $"Circuit tsy fantatra: {circuitId}");
            return false;
        }

        ActiveCircuit = circuit;
        currentStep = 0;
        segmentProgressKm = 0f;
        CurrentAriary = StartingAriary;
        FuelLevel = 100f;
        VehicleHealth = 100f;
        TotalJourneyTimeHours = 0f;
        IsUnderRepair = false;
        RepairTimeRemainingHours = 0f;
        IsGameOver = false;
        PassengerReservations.Clear();

        Log(LogLevel.Info, $"Circuit: {circuit.circuitName} ({circuit.roadNumber}) | Depart: {circuit.departureStationName}, {circuit.departureStationDistrict} | Arrivee: {circuit.arrivalStationName}");
        LogStatus();
        return true;
    }

    public bool BookTicket(string passengerName, int daysBeforeDeparture, TicketPurchaseMethod method, int destinationCityIndex)
    {
        if (IsGameOver)
        {
            Log(LogLevel.Warning, "Tsy azo atao ny famandrihana rehefa vita ny lalao.");
            return false;
        }

        if (string.IsNullOrWhiteSpace(passengerName))
        {
            Log(LogLevel.Warning, "Anarana mpandeha tsy mety.");
            return false;
        }

        if (daysBeforeDeparture < 1 || daysBeforeDeparture > 30)
        {
            Log(LogLevel.Info, "Ny famandrihana dia azo atao manomboka 1 andro ka hatramin'ny 30 andro mialoha ny dia.");
            return false;
        }

        if (destinationCityIndex <= currentStep || destinationCityIndex >= CityList.Count)
        {
            Log(LogLevel.Warning, "Toerana fidirana tsy mety.");
            return false;
        }

        if (PassengerReservations.Count >= maxPassengerCapacity)
        {
            Log(LogLevel.Info, "Feno ny toerana ao anaty fiara!");
            return false;
        }

        long ticketPrice = CityList[destinationCityIndex].ticketPriceAriary - CityList[currentStep].ticketPriceAriary;

        PassengerReservations.Add(new ReservationInfo
        {
            passengerName = passengerName,
            daysInAdvance = daysBeforeDeparture,
            purchaseMethod = method,
            isConfirmed = true,
            ticketPricePaidAriary = ticketPrice,
            destinationCityIndex = destinationCityIndex
        });
        CurrentAriary += ticketPrice;
        Log(LogLevel.Info, $"Voasoratra soa aman-tsara ny anaran'i {passengerName} (Fandrosoana: {daysBeforeDeparture} andro mialoha, Vidiny: {ticketPrice} Ar).");
        return true;
    }

    public void Drive(float distanceKm)
    {
        if (IsGameOver || IsUnderRepair || distanceKm <= 0f || IsJourneyCompleted)
        {
            return;
        }

        float kmDriven = Math.Min(distanceKm, RemainingKmToNextCity);
        if (kmDriven <= 0f)
        {
            return;
        }

        RoadCondition condition = CityList[currentStep].conditionToNextCity;
        float damageMultiplier;
        float fuelConsumptionMultiplier;

        switch (condition)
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

        FuelLevel = Clamp(FuelLevel - kmDriven * 0.05f * fuelConsumptionMultiplier, 0f, 100f);
        VehicleHealth = Clamp(VehicleHealth - kmDriven * 0.02f * damageMultiplier, 0f, 100f);
        TotalJourneyTimeHours += kmDriven / SegmentAverageSpeedKmh;
        segmentProgressKm += kmDriven;

        SimulateRoadTrafficEncounters();
        CheckMechanicalBreakdown();

        if (FuelLevel <= 0f || VehicleHealth <= 0f)
        {
            IsGameOver = true;
            Log(LogLevel.Error, "Game Over!");
            GameOver?.Invoke();
        }
    }

    public bool Refuel(float percent)
    {
        if (IsGameOver || IsUnderRepair || percent <= 0f)
        {
            return false;
        }

        float amount = Math.Min(percent, 100f - FuelLevel);
        long cost = (long)Math.Ceiling(amount * FuelPricePerPercentAriary);

        if (amount <= 0f || cost > CurrentAriary)
        {
            Log(LogLevel.Warning, "Tsy azo atao ny fameno solika.");
            return false;
        }

        FuelLevel = Clamp(FuelLevel + amount, 0f, 100f);
        CurrentAriary -= cost;
        Log(LogLevel.Info, $"Solika nampiana: {amount:F1}% ({cost} Ar).");
        return true;
    }

    public bool RepairVehicle(float percent)
    {
        if (IsGameOver || IsUnderRepair || percent <= 0f)
        {
            return false;
        }

        float amount = Math.Min(percent, 100f - VehicleHealth);
        long cost = (long)Math.Ceiling(amount * RepairPricePerPercentAriary);

        if (amount <= 0f || cost > CurrentAriary)
        {
            Log(LogLevel.Warning, "Tsy azo atao ny fanamboarana.");
            return false;
        }

        VehicleHealth = Clamp(VehicleHealth + amount, 0f, 100f);
        CurrentAriary -= cost;
        TotalJourneyTimeHours += amount / 25f;
        Log(LogLevel.Info, $"Fanamboarana vita: {amount:F1}% ({cost} Ar).");
        return true;
    }

    public void TakeMealBreak()
    {
        if (IsGameOver)
        {
            return;
        }

        float breakDuration = random.Range(1.0f, 1.5f);
        TotalJourneyTimeHours += breakDuration;
        Log(LogLevel.Info, $"Fiantsorohana sakafo mandritra ny {breakDuration:F1} ora eny an-dalana.");
    }

    public void TakeOvernightStop()
    {
        if (IsGameOver)
        {
            return;
        }

        float stopDuration = random.Range(9.0f, 14.0f);
        TotalJourneyTimeHours += stopDuration;
        Log(LogLevel.Info, $"Fijanonana alina noho ny fahasarotan'ny lalana ({stopDuration:F1} ora).");
    }

    public void CheckMechanicalBreakdown()
    {
        if (IsGameOver)
        {
            return;
        }

        if (VehicleHealth < 60f && random.Value < 0.25f)
        {
            float repairDuration = random.Range(3.0f, 24.0f);
            IsUnderRepair = true;
            RepairTimeRemainingHours = repairDuration;
            Log(LogLevel.Error, $"Simba ny fiara! Fotoana ilaina amin'ny fanamboarana azy: {repairDuration:F1} ora.");
        }
    }

    public void AdvanceRepairTime(float hoursElapsed)
    {
        if (!IsUnderRepair || hoursElapsed <= 0f)
        {
            return;
        }

        RepairTimeRemainingHours -= hoursElapsed;
        TotalJourneyTimeHours += hoursElapsed;

        if (RepairTimeRemainingHours <= 0f)
        {
            ResolveRepair();
        }
    }

    private void ResolveRepair()
    {
        IsUnderRepair = false;
        RepairTimeRemainingHours = 0f;
        VehicleHealth = Clamp(VehicleHealth + 30f, 0f, 100f);
        Log(LogLevel.Info, "Vita ny fanamboarana ny fiara ary afaka mandeha indray.");
    }

    public void SimulateRoadTrafficEncounters(List<TrafficVehicle> activeRoadTraffic = null)
    {
        activeRoadTraffic = activeRoadTraffic ?? RoadTraffic;

        if (activeRoadTraffic == null || activeRoadTraffic.Count == 0)
        {
            return;
        }

        int randomIndex = (int)Math.Floor(random.Range(0, activeRoadTraffic.Count));
        randomIndex = Math.Min(randomIndex, activeRoadTraffic.Count - 1);
        TrafficVehicle encountered = activeRoadTraffic[randomIndex];
        Log(LogLevel.Info, $"Fifamoivoizana eny an-dalana: Nandalo ny {encountered.vehicleName} mandeha amin'ny hafainganam-pandeha {encountered.currentSpeed} km/h.");
    }

    public bool ArriveAtCity()
    {
        if (IsGameOver || IsUnderRepair || IsJourneyCompleted)
        {
            return false;
        }

        if (RemainingKmToNextCity > ArrivalToleranceKm)
        {
            Log(LogLevel.Warning, $"Tsy mbola tonga: {RemainingKmToNextCity:F1} km no tsy mbola lany.");
            return false;
        }

        currentStep++;
        segmentProgressKm = 0f;
        City arrived = CityList[currentStep];

        PassengerReservations.RemoveAll(r => r.destinationCityIndex == currentStep);

        if (arrived.hasPajakBarazy)
        {
            CurrentAriary -= ControlFeeAriary;
        }

        if (arrived.hasTaxiBrousseCooperativeQueue)
        {
            CurrentAriary -= CooperativeQueueFeeAriary;
        }

        if (!IsJourneyCompleted)
        {
            TakeMealBreak();
        }

        if (arrived.isOvernightStopover)
        {
            TakeOvernightStop();
        }

        Log(LogLevel.Info, $"Arrived at {arrived.cityName}. Total journey time: {TotalJourneyTimeHours:F1} hours.");
        LogStatus();
        if (IsJourneyCompleted)
        {
            JourneyCompleted?.Invoke();
        }
        return true;
    }

    public void LogStatus()
    {
        Log(LogLevel.Info, $"Circuit: {ActiveCircuit.circuitName} | Ariary: {CurrentAriary} | Fuel: {FuelLevel}% | Health: {VehicleHealth}% | Passengers: {PassengerCount} | Total Time: {TotalJourneyTimeHours:F1}h");
    }

    private static float Clamp(float value, float min, float max) => value < min ? min : (value > max ? max : value);
}

[CreateAssetMenu(fileName = "RouteCircuitDefinition", menuName = "Carnag/Route Circuit")]
public class RouteCircuitDefinition : ScriptableObject
{
    public string circuitId;
    public string circuitName;
    public string roadNumber;
    public string departureStationName;
    public string departureStationDistrict;
    public string arrivalStationName;
    public List<City> cities = new List<City>();

    public RouteCircuit ToRuntimeCircuit()
    {
        return new RouteCircuit
        {
            circuitId = circuitId,
            circuitName = circuitName,
            roadNumber = roadNumber,
            departureStationName = departureStationName,
            departureStationDistrict = departureStationDistrict,
            arrivalStationName = arrivalStationName,
            cities = new List<City>(cities)
        };
    }

    public static RouteCircuitDefinition CreateRuntime(string circuitId, string circuitName, string roadNumber, string departureStationName, string departureStationDistrict, string arrivalStationName, List<City> cities)
    {
        var definition = CreateInstance<RouteCircuitDefinition>();
        definition.circuitId = circuitId;
        definition.circuitName = circuitName;
        definition.roadNumber = roadNumber;
        definition.departureStationName = departureStationName;
        definition.departureStationDistrict = departureStationDistrict;
        definition.arrivalStationName = arrivalStationName;
        definition.cities = cities;
        return definition;
    }
}

public static class DefaultCircuitCatalog
{
    public static List<RouteCircuitDefinition> BuildAll()
    {
        return new List<RouteCircuitDefinition>
        {
            RouteCircuitDefinition.CreateRuntime(
                "rn7-sud", "RN7 (Antananarivo - Toliara)", "RN7",
                "Fasan'ny Karana", "Sud (Andoharanofotsy)", "Gare routière de Toliara",
                new List<City>
                {
                    new City { cityName = "Antananarivo", region = RegionMadagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 0f, ticketPriceAriary = 0L },
                    new City { cityName = "Antsirabe", region = RegionMadagascar.Vakinankaratra, distanceFromStart = 170f, conditionToNextCity = RoadCondition.Bumpy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 3.5f, ticketPriceAriary = 25000L },
                    new City { cityName = "Ambositra", region = RegionMadagascar.AmoronIMania, distanceFromStart = 250f, conditionToNextCity = RoadCondition.Potholes, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = false, isOvernightStopover = false, estimatedTravelDurationHours = 5.5f, ticketPriceAriary = 40000L },
                    new City { cityName = "Fianarantsoa", region = RegionMadagascar.HauteMatsiatra, distanceFromStart = 410f, conditionToNextCity = RoadCondition.Muddy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 9.0f, ticketPriceAriary = 60000L },
                    new City { cityName = "Ihosy", region = RegionMadagascar.Ihorombe, distanceFromStart = 600f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = false, isOvernightStopover = false, estimatedTravelDurationHours = 13.5f, ticketPriceAriary = 90000L },
                    new City { cityName = "Toliara", region = RegionMadagascar.AtsimoAndrefana, distanceFromStart = 900f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 18.0f, ticketPriceAriary = 100000L }
                }),
            RouteCircuitDefinition.CreateRuntime(
                "rn2-est", "RN2 (Antananarivo - Toamasina)", "RN2",
                "Ampasampito", "Est", "Gare routière de Toamasina",
                new List<City>
                {
                    new City { cityName = "Antananarivo", region = RegionMadagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 0f, ticketPriceAriary = 0L },
                    new City { cityName = "Moramanga", region = RegionMadagascar.AlaotraMangoro, distanceFromStart = 110f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 2.5f, ticketPriceAriary = 10000L },
                    new City { cityName = "Brickaville", region = RegionMadagascar.Atsinanana, distanceFromStart = 280f, conditionToNextCity = RoadCondition.Bumpy, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = false, isOvernightStopover = false, estimatedTravelDurationHours = 5.0f, ticketPriceAriary = 18000L },
                    new City { cityName = "Toamasina", region = RegionMadagascar.Atsinanana, distanceFromStart = 369f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 7.0f, ticketPriceAriary = 25000L }
                }),
            RouteCircuitDefinition.CreateRuntime(
                "rn4-nord", "RN4 (Antananarivo - Mahajanga)", "RN4",
                "Ambodivona", "Nord", "Avenue du 14 Octobre 1960 (Mahajanga)",
                new List<City>
                {
                    new City { cityName = "Antananarivo", region = RegionMadagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 0f, ticketPriceAriary = 0L },
                    new City { cityName = "Maevatanana", region = RegionMadagascar.Betsiboka, distanceFromStart = 330f, conditionToNextCity = RoadCondition.Bumpy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 6.0f, ticketPriceAriary = 35000L },
                    new City { cityName = "Mahajanga", region = RegionMadagascar.Boeny, distanceFromStart = 570f, conditionToNextCity = RoadCondition.Potholes, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 11.0f, ticketPriceAriary = 65000L }
                }),
            RouteCircuitDefinition.CreateRuntime(
                "rn13-tolagnaro", "RN7 / RN13 (Antananarivo - Fort-Dauphin / Tolagnaro)", "RN7 / RN13",
                "Fasan'ny Karana", "Sud (Andoharanofotsy)", "Gare routière de Tolagnaro",
                new List<City>
                {
                    new City { cityName = "Antananarivo", region = RegionMadagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 0f, ticketPriceAriary = 0L },
                    new City { cityName = "Fianarantsoa", region = RegionMadagascar.HauteMatsiatra, distanceFromStart = 410f, conditionToNextCity = RoadCondition.Muddy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 9.0f, ticketPriceAriary = 60000L },
                    new City { cityName = "Ihosy", region = RegionMadagascar.Ihorombe, distanceFromStart = 600f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = true, estimatedTravelDurationHours = 13.5f, ticketPriceAriary = 90000L },
                    new City { cityName = "Betroka", region = RegionMadagascar.Ihorombe, distanceFromStart = 718f, conditionToNextCity = RoadCondition.Potholes, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = true, estimatedTravelDurationHours = 18.0f, ticketPriceAriary = 115000L },
                    new City { cityName = "Ambovombe", region = RegionMadagascar.Androy, distanceFromStart = 981f, conditionToNextCity = RoadCondition.Muddy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = true, estimatedTravelDurationHours = 27.0f, ticketPriceAriary = 135000L },
                    new City { cityName = "Tolagnaro (Fort-Dauphin)", region = RegionMadagascar.Anosy, distanceFromStart = 1095f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, isOvernightStopover = false, estimatedTravelDurationHours = 28.5f, ticketPriceAriary = 150000L }
                })
        };
    }
}

public class UnityEngineRandomProvider : IRandomProvider
{
    public float Range(float min, float max) => UnityEngine.Random.Range(min, max);
    public float Value => UnityEngine.Random.value;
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

    [Tooltip("Laisser vide pour utiliser le catalogue par defaut (DefaultCircuitCatalog). Assigner des .asset RouteCircuitDefinition ici pour les rendre editables dans l'Inspector.")]
    public List<RouteCircuitDefinition> circuitDefinitions = new List<RouteCircuitDefinition>();

    private TaxiBrousseSimulation simulation;

    public RouteCircuit ActiveCircuit => simulation.ActiveCircuit;
    public List<City> cityList => simulation.CityList;
    public string routeName => simulation.ActiveCircuit.circuitName;
    public string departureStation => simulation.ActiveCircuit.departureStationName;
    public long currentAriary => simulation.CurrentAriary;
    public float fuelLevel => simulation.FuelLevel;
    public float vehicleHealth => simulation.VehicleHealth;
    public float totalJourneyTimeHours => simulation.TotalJourneyTimeHours;
    public bool isUnderRepair => simulation.IsUnderRepair;
    public float repairTimeRemainingHours => simulation.RepairTimeRemainingHours;
    public bool isGameOver => simulation.IsGameOver;
    public List<ReservationInfo> passengerReservations => simulation.PassengerReservations;
    public int passengerCount => simulation.PassengerCount;
    public float remainingKmToNextCity => simulation.RemainingKmToNextCity;
    public bool isJourneyCompleted => simulation.IsJourneyCompleted;

    void Awake()
    {
        List<RouteCircuitDefinition> definitions = circuitDefinitions != null && circuitDefinitions.Count > 0
            ? circuitDefinitions
            : DefaultCircuitCatalog.BuildAll();

        List<RouteCircuit> runtimeCircuits = definitions.Select(d => d.ToRuntimeCircuit()).ToList();

        simulation = new TaxiBrousseSimulation(runtimeCircuits, maxPassengerCapacity, new UnityEngineRandomProvider());
        simulation.RoadTraffic = activeRoadTraffic;
        simulation.OnLog += HandleSimulationLog;
    }

    void OnDestroy()
    {
        if (simulation != null)
        {
            simulation.OnLog -= HandleSimulationLog;
        }
    }

    private void HandleSimulationLog(LogLevel level, string message)
    {
        switch (level)
        {
            case LogLevel.Warning:
                Debug.LogWarning(message);
                break;
            case LogLevel.Error:
                Debug.LogError(message);
                break;
            default:
                Debug.Log(message);
                break;
        }
    }

    public bool SelectCircuit(string circuitId) => simulation.SelectCircuit(circuitId);

    public bool BookTicket(string passengerName, int daysBeforeDeparture, TicketPurchaseMethod method, int destinationCityIndex)
        => simulation.BookTicket(passengerName, daysBeforeDeparture, method, destinationCityIndex);

    public void Drive(float distanceDelta) => simulation.Drive(distanceDelta);

    public bool ArriveAtCity() => simulation.ArriveAtCity();

    public bool Refuel(float percent) => simulation.Refuel(percent);

    public bool RepairVehicle(float percent) => simulation.RepairVehicle(percent);

    public void AdvanceRepairTime(float hoursElapsed) => simulation.AdvanceRepairTime(hoursElapsed);

    public void DisplayStatus() => simulation.LogStatus();
}
