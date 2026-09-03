using System.Collections.Generic;
using UnityEngine;

public enum RoadCondition { Smooth, Bumpy, Potholes, Muddy }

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
    [Header("Route & Geography")]
    public string routeName = "RN7 (Antananarivo - Toliara)";
    public List<City> cityList = new List<City>
    {
        new City { cityName = "Antananarivo", region = "Analamanga", distanceFromStart = 0f, conditionToNextCity = RoadCondition.Smooth },
        new City { cityName = "Antsirabe", region = "Vakinankaratra", distanceFromStart = 170f, conditionToNextCity = RoadCondition.Bumpy },
        new City { cityName = "Ambositra", region = "Amoron'i Mania", distanceFromStart = 250f, conditionToNextCity = RoadCondition.Potholes },
        new City { cityName = "Fianarantsoa", region = "Haingo Matsiatra", distanceFromStart = 410f, conditionToNextCity = RoadCondition.Muddy },
        new City { cityName = "Ihosy", region = "Ihorombe", distanceFromStart = 600f, conditionToNextCity = RoadCondition.Smooth },
        new City { cityName = "Toliara", region = "Atsimo-Andrefana", distanceFromStart = 900f, conditionToNextCity = RoadCondition.Smooth }
    };

    [Header("Vehicle & Economy Stats")]
    public float currentAriary = 500000f; // Vola an-tanana (Ariary)
    public float fuelLevel = 100f;       // Solika (%)
    public float vehicleHealth = 100f;   // Toetry ny fiara (%)
    
    private int currentStep = 0;

    void Start()
    {
        Debug.Log($"--- Nesorina teto {routeName} ny Taxi-Brousse ---");
        DisplayStatus();
    }

    // Fomba entina mampandeha ny fiara sy mitsara ny lalana
    public void Drive(float distanceDelta)
    {
        if (currentStep >= cityList.Count - 1)
        {
            Debug.Log("Tonga soa soa aman-tsara any amin'ny farany ny dia!");
            return;
        }

        City targetCity = cityList[currentStep + 1];
        
        // 1. FITSARANA NY LALANA (Road Physics & Penalties)
        float damageMultiplier = 1f;
        float fuelConsumptionMultiplier = 1f;

        switch (targetCity.conditionToNextCity)
        {
            case RoadCondition.Bumpy:
                damageMultiplier = 1.5f;
                fuelConsumptionMultiplier = 1.2f;
                break;
            case RoadCondition.Potholes:
                damageMultiplier = 3.0f; // Betsaka ny lavaka
                fuelConsumptionMultiplier = 1.5f;
                break;
            case RoadCondition.Muddy:
                damageMultiplier = 2.0f; // Fotaka / Tany mena
                fuelConsumptionMultiplier = 2.0f;
                break;
            case RoadCondition.Smooth:
            default:
                damageMultiplier = 0.5f;
                fuelConsumptionMultiplier = 1.0f;
                break;
        }

        // Fanaovana kajy ny fandaniana
        fuelLevel -= distanceDelta * 0.05f * fuelConsumptionMultiplier;
        vehicleHealth -= distanceDelta * 0.02f * damageMultiplier;

        Debug.Log($"Mandeha amin'ny lalana: {targetCity.conditionToNextCity} | Fahavoazana: -{damageMultiplier}x");

        // Fijerena raha tonga tamin'ny tanàna manaraka
        // (Ohatra tsotra: heverina fa mitombo hatrany ny halavirana nandehanana)
        if (fuelLevel <= 0 || vehicleHealth <= 0)
        {
            Debug.LogError("Tapitra ny solika na simba tanteraka ilay Taxi-Brousse eny an-dalana!");
        }
    }

    // 2. RAFITRA ARA-BOLA (Economy & Recette)
    public void ArriveAtCity()
    {
        if (currentStep < cityList.Count - 1)
        {
            currentStep++;
            City arrived = cityList[currentStep];
            
            // Ahazoana vola (Recette) ny fahatongavana amin'ny tanàna iray
            float ticketRevenue = 150000f; 
            currentAriary += ticketRevenue;

            Debug.Log($"Tongasoa eto {arrived.cityName} ({arrived.region})! Vola azo tamin'ny mpandeha: +{ticketRevenue} Ariary.");
            DisplayStatus();
        }
    }

    public void DisplayStatus()
    {
        Debug.Log($"[STATUS] Vola: {currentAriary} Ar | Solika: {fuelLevel}% | Toetry ny Fiara: {vehicleHealth}%");
    }
}
