using System.Collections.Generic;
using UnityEngine;

public enum RoadCondition { Tarmac, Bumpy, Potholes, Muddy }

public enum Region Madagascar
{
    Analamanga, Vakinankaratra, AmoronIMania, HauteMatsiatra, Ihorombe, AtsimoAndrefana,
    Atsinanana, Analanjirofo, AtsimoAtsinanana, Vatovavy, Fitovinany,
    Boeny, Sofia, Betsiboka, Melaky,
    Diana, Sava,
    AlaotraMangoro, Anosy, Androy, Menabe, Bongolava, Itasy
}

[System.Serializable]
public struct City
{
    public string cityName;
    public Region Madagascar region;
    public float distanceFromStart;
    public RoadCondition conditionToNextCity;
    public bool hasPajakBarazy;
    public bool hasTaxiBrousseCooperativeQueue;
}

public class MadagascarTaxiBrousseGame : MonoBehaviour
{
    public string routeName = "RN7 (Antananarivo - Toliara)";
    public List<City> cityList = new List<City>
    {
        new City { cityName = "Antananarivo", region = Region Madagascar.Analamanga, distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true },
        new City { cityName = "Antsirabe", region = Region Madagascar.Vakinankaratra, distanceFromStart = 170f, conditionToNextCity = RoadCondition.Bumpy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true },
        new City { cityName = "Ambositra", region = Region Madagascar.AmoronIMania, distanceFromStart = 250f, conditionToNextCity = RoadCondition.Potholes, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = false },
        new City { cityName = "Fianarantsoa", region = Region Madagascar.HauteMatsiatra, distanceFromStart = 410f, conditionToNextCity = RoadCondition.Muddy, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = true },
        new City { cityName = "Ihosy", region = Region Madagascar.Ihorombe, distanceFromStart = 600f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = true, hasTaxiBrousseCooperativeQueue = false },
        new City { cityName = "Toliara", region = Region Madagascar.AtsimoAndrefana, distanceFromStart = 900f, conditionToNextCity = RoadCondition.Tarmac, hasPajakBarazy = false, hasTaxiBrousseCooperativeQueue = true }
    };

    public float currentAriary = 500000f;
    public float fuelLevel = 100f;
    public float vehicleHealth = 100f;
    public int passengerCount = 18;
    
    private int currentStep = 0;

    void Start()
    {
        Debug.Log("Route: " + routeName);
        DisplayStatus();
    }

    public void Drive(float distanceDelta)
    {
        if (currentStep >= cityList.Count - 1)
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

        if (targetCity.hasPajakBarazy)
        {
            float controleFee = 25000f;
            currentAriary -= controleFee;
        }

        if (fuelLevel <= 0 || vehicleHealth <= 0)
        {
            Debug.LogError("Game Over!");
        }
    }

    public void ArriveAtCity()
    {
        if (currentStep < cityList.Count - 1)
        {
            currentStep++;
            City arrived = cityList[currentStep];
            float ticketRevenue = passengerCount * 25000f;
            currentAriary += ticketRevenue;

            if (arrived.hasTaxiBrousseCooperativeQueue)
            {
                currentAriary -= 15000f;
            }

            DisplayStatus();
        }
    }

    public void DisplayStatus()
    {
        Debug.Log($"Ariary: {currentAriary} | Fuel: {fuelLevel}% | Health: {vehicleHealth}% | Passengers: {passengerCount}");
    }
}
