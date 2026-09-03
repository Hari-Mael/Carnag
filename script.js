async function fetchTaxiBrousseData() {
    try {
        const response = await fetch('http://localhost:5000/api/route');
        const data = await response.json();
        console.log("Zotra voaray:", data.routeName);
        console.log("Toerana sy Vidin-tiketika:", data.cities);
    } catch (error) {
        console.error("Tsy tafiditra tamin'ny server:", error);
    }
}

async function sendReservation(passengerName, daysInAdvance) {
    const response = await fetch('http://localhost:5000/api/reserve', {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({ passengerName, daysInAdvance })
    });
    const result = await response.json();
    console.log(result.message);
}

fetchTaxiBrousseData();
