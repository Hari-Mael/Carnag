using System.Collections.Generic;
using UnityEngine;

public enum RoadCondition { Tarmac, Bumpy, Potholes, Muddy }

[System.Serializable]
public struct City
{
    public string cityName;
    public string region;
    public float distanceFromStart;
    public RoadCondition conditionToNextCity;
}

public class MadagascarTaxiBrousseGame : MonoBehaviour
{
    public string routeName = "RN7 (Antananarivo - Toliara)";
    public List<City> cityList = new List<City>
    {
        new City { cityName = "Antananarivo", region = "Analamanga", distanceFromStart = 0f, conditionToNextCity = RoadCondition.Tarmac },
        new City { cityName = "Antsirabe", region = "Vakinankaratra", distanceFromStart = 170f, conditionToNextCity = RoadCondition.Bumpy },
        new City { cityName = "Ambositra", region = "Amoron'i Mania", distanceFromStart = 250f, conditionToNextCity = RoadCondition.Potholes },
        new City { cityName = "Fianarantsoa", region = "Haingo Matsiatra", distanceFromStart = 410f, conditionToNextCity = RoadCondition.Muddy },
        new City { cityName = "Ihosy", region = "Ihorombe", distanceFromStart = 600f, conditionToNextCity = RoadCondition.Tarmac },
        new City { cityName = "Toliara", region = "Atsimo-Andrefana", distanceFromStart = 900f, conditionToNextCity = RoadCondition.Tarmac }
    };

    public float currentAriary = 500000f;
    public float fuelLevel = 100f;
    public float vehicleHealth = 100f;
    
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
            float ticketRevenue = 150000f;
            currentAriary += ticketRevenue;
            DisplayStatus();
        }
    }

    public void DisplayStatus()
    {
        Debug.Log($"Ariary: {currentAriary} | Fuel: {fuelLevel}% | Health: {vehicleHealth}%");
    }
}
