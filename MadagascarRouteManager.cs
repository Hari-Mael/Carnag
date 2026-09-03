using System.Collections.Generic;
using UnityEngine;

public class MadagascarRouteManager : MonoBehaviour
{
    [System.Serializable]
    public struct City
    {
        public string cityName;
        public string region;
        public float distanceFromStart; // Halavirana refesina amin'ny KM
    }

    [Header("Route Settings (e.g., RN7)")]
    public string routeName = "RN7 (Antananarivo - Toliara)";
    
    [Header("List of Cities along the Route")]
    public List<City> cityList = new List<City>
    {
        new City { cityName = "Antananarivo", region = "Analamanga", distanceFromStart = 0f },
        new City { cityName = "Antsirabe", region = "Vakinankaratra", distanceFromStart = 170f },
        new City { cityName = "Ambositra", region = "Amoron'i Mania", distanceFromStart = 250f },
        new City { cityName = "Fianarantsoa", region = "Haingo Matsiatra", distanceFromStart = 410f },
        new City { cityName = "Ihosy", region = "Ihorombe", distanceFromStart = 600f },
        new City { cityName = "Toliara", region = "Atsimo-Andrefana", distanceFromStart = 900f }
    };

    private int currentStep = 0;

    void Start()
    {
        Debug.Log("Journey started on route: " + routeName);
        DisplayCurrentPosition();
    }

    public void MoveToNextCity(float distanceTraveled)
    {
        if (currentStep < cityList.Count - 1)
        {
            float nextCityDistance = cityList[currentStep + 1].distanceFromStart;

            if (distanceTraveled >= nextCityDistance)
            {
                currentStep++;
                Debug.Log("Welcome to: " + cityList[currentStep].cityName);
            }
        }
        else
        {
            Debug.Log("You have reached the final destination safely!");
        }
    }

    public void DisplayCurrentPosition()
    {
        City current = cityList[currentStep];
        Debug.Log($"Current location: {current.cityName} (Region: {current.region})");
    }
}
