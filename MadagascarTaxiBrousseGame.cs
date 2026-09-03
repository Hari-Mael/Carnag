using System.Collections.Generic;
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
    public float estimatedTravelDurationHours;
    public float ticketPriceAriary;
}

[System.Serializable]
public struct ReservationInfo
{
    passengerName string;
    public int daysInAdvance;
    public TicketPurchaseMethod purchaseMethod;
    public bool isConfirmed;
}

public class MadagascarTaxiBrousseGame : MonoBehaviour
{
    public string routeName = "RN7 (Antananarivo - Toliara)";
    public string departureStation = "Fasan'ny Karana";
    public int departuresPerWeek = 14;

    [Header("Vehicle Specifications (Cooperative Standard)")]
    public string vehicleModel = "Mercedes-Benz Sprinter (Car 9 places à 18 places)";
    public int maxPassengerCapacity = 18;
    public List<string> cooperativeFleetTypes = new List<string> { "Mercedes Sprinter", "Mazda TCT", "Hyundai County", "Renault Master" };

    public List<City> cityList = new List<City>
    {
        new City { cityName = "Antananarivo", region = RegionMadagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, estimatedTravelDurationHours = 0f, ticketPriceAriary = 0f },
        new City { cityName = "Antsirabe", region = RegionMadagascar.Vakinankaratra, distanceFromStart = 170f, conditionToNextCity = RoadCondition.Bumpy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, estimatedTravelDurationHours = 3.5f, ticketPriceAriary = 25000f },
        new City { cityName = "Ambositra", region = RegionMadagascar.AmoronIMania, distanceFromStart = 250f, conditionToNextCity = RoadCondition.Potholes, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = false, estimatedTravelDurationHours = 5.5f, ticketPriceAriary = 40000f },
        new City { cityName = "Fianarantsoa", region = RegionMadagascar.HauteMatsiatra, distanceFromStart = 410f, conditionToNextCity = RoadCondition.Muddy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true, estimatedTravelDurationHours = 9.0f, ticketPriceAriary = 60000f },
        new City { cityName = "Ihosy", region = RegionMadagascar.Ihorombe, distanceFromStart = 600f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = false, estimatedTravelDurationHours = 13.5f, ticketPriceAriary = 90000f },
        new City { cityName = "Toliara", region = RegionMadagascar.AtsimoAndrefana, distanceFromStart = 900f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true, estimatedTravelDurationHours = 18.0f, ticketPriceAriary = 120000f }
    };

    public List<TrafficVehicle> activeRoadTraffic = new List<TrafficVehicle>
    {
        new TrafficVehicle { vehicleName = "Sprinter Cotrans", vehicleType = TrafficVehicleType.Sprinter, currentSpeed = 70f },
        new TrafficVehicle { vehicleName = "Camion Semi-Remorque", vehicleType = TrafficVehicleType.SemiRemorque, currentSpeed = 40f },
        new TrafficVehicle { vehicleName = "4x4 Fanjakana", vehicleType = TrafficVehicleType.SUV4x4, currentSpeed = 85f },
        new TrafficVehicle { vehicleName = "Sarety Omby", vehicleType = TrafficVehicleType.ZebuCart, currentSpeed = 5f }
    };

    public float currentAriary = 500000f;
    public float fuelLevel = 100f;
    public float vehicleHealth = 100f;
    public int passengerCount = 18;
    public float totalJourneyTimeHours = 0f;
    public bool isUnderRepair = false;
    public float repairTimeRemainingHours = 0f;

    public List<ReservationInfo> passengerReservations = new List<ReservationInfo>();
    
    private int currentStep = 0;

    void Start()
    {
        Debug.Log($"Route: {routeName} | Station: {departureStation} | Vehicle: {vehicleModel} | Capacity: {maxPassengerCapacity}");
        DisplayStatus();
    }

    public void BookTicket(string passengerName, int daysBeforeDeparture, TicketPurchaseMethod method)
    {
        if (daysBeforeDeparture >= 1 && daysBeforeDeparture <= 30)
        {
            if (passengerReservations.Count < maxPassengerCapacity)
            {
                ReservationInfo newRes = new ReservationInfo
                {
                    passengerName = passengerName,
                    daysInAdvance = daysBeforeDeparture,
                    purchaseMethod = method,
                    isConfirmed = true
                };
                passengerReservations.Add(newRes);
                Debug.Log($"Voasoratra soa aman-tsara ny anaran'i {passengerName} (Fandrosoana: {daysBeforeDeparture} andro mialoha).");
            }
            else
            {
                Debug.Log("Feno ny toerana ao anaty fiara!");
            }
        }
        else
        {
            Debug.Log("Ny famandrihana dia azo atao manomboka 1 andro ka hatramin'ny 30 andro mialoha ny dia.");
        }
    }

    public void Drive(float distanceDelta)
    {
        if (currentStep >= cityList.Count - 1 || isUnderRepair)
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

        fuelLevel -= distanceDelta * 0.05f * fuelConsumptionMultiplier;
        vehicleHealth -= distanceDelta * 0.02f * damageMultiplier;
        totalJourneyTimeHours += (distanceDelta / 50f);

        if (targetCity.hasPajakBarazy)
        {
            float controleFee = 25000f;
            currentAriary -= controleFee;
        }

        SimulateRoadTrafficEncounters();
        CheckMechanicalBreakdown();

        if (fuelLevel <= 0 || vehicleHealth <= 0)
        {
            Debug.LogError("Game Over!");
        }
    }

    public void TakeMealBreak()
    {
        float breakDuration = Random.Range(1.0f, 1.5f);
        totalJourneyTimeHours += breakDuration;
        Debug.Log($"Fiantsorohana sakafo mandritra ny {breakDuration:F1} ora eny an-dalana.");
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

    public void ResolveRepair()
    {
        if (isUnderRepair)
        {
            isUnderRepair = false;
            repairTimeRemainingHours = 0f;
            vehicleHealth += 30f;
            Debug.Log("Vita ny fanamboarana ny fiara ary afaka mandeha indray.");
        }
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
        if (currentStep < cityList.Count - 1 && !isUnderRepair)
        {
            currentStep++;
            City arrived = cityList[currentStep];
            float ticketRevenue = passengerCount * arrived.ticketPriceAriary;
            currentAriary += ticketRevenue;

            if (arrived.hasTaxiBrousseCooperativeQueue)
            {
                currentAriary -= 15000f;
            }

            TakeMealBreak();

            Debug.Log($"Arrived at {arrived.cityName}. Total journey time: {totalJourneyTimeHours:F1} hours.");
            DisplayStatus();
        }
    }

    public void DisplayStatus()
    {
        Debug.Log($"Ariary: {currentAriary} | Fuel: {fuelLevel}% | Health: {vehicleHealth}% | Passengers: {passengerCount} | Total Time: {totalJourneyTimeHours:F1}h");
    }
}
