const API_BASE_URL = window.CARNAG_API_BASE_URL || 'http://localhost:5000';

async function fetchCircuits() {
    const response = await fetch(`${API_BASE_URL}/api/circuits`);
    if (!response.ok) {
        throw new Error(`Circuits fetch failed: HTTP ${response.status}`);
    }
    const circuits = await response.json();
    circuits.forEach((circuit) => {
        console.log(`${circuit.circuitName} — gare: ${circuit.departureStationName} (${circuit.departureStationDistrict})`);
    });
    return circuits;
}

async function fetchCircuitRoute(circuitId) {
    const response = await fetch(`${API_BASE_URL}/api/circuits/${encodeURIComponent(circuitId)}/route`);
    if (!response.ok) {
        throw new Error(`Route fetch failed for ${circuitId}: HTTP ${response.status}`);
    }
    const data = await response.json();
    console.log("Zotra voaray:", data.circuitName);
    console.log("Toerana sy Vidin-tiketika:", data.cities);
    return data;
}

async function sendReservation(circuitId, passengerName, daysInAdvance, destinationCity) {
    const response = await fetch(`${API_BASE_URL}/api/circuits/${encodeURIComponent(circuitId)}/reserve`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({ passengerName, daysInAdvance, destinationCity })
    });
    const result = await response.json().catch(() => ({}));
    if (!response.ok) {
        throw new Error(result.message || `Reservation failed: HTTP ${response.status}`);
    }
    console.log(result.message);
    return result;
}

async function init() {
    const circuits = await fetchCircuits();
    if (circuits.length > 0) {
        await fetchCircuitRoute(circuits[0].circuitId);
    }
}

init().catch((error) => {
    console.error("Tsy tafiditra tamin'ny server:", error);
});
