import os
import threading
import uuid

from flask import Flask, jsonify, request

app = Flask(__name__)

ALLOWED_ORIGINS = os.environ.get("CARNAG_ALLOWED_ORIGINS", "http://localhost:8000").split(",")


@app.after_request
def add_cors_headers(response):
    origin = request.headers.get("Origin")
    if origin in ALLOWED_ORIGINS:
        response.headers["Access-Control-Allow-Origin"] = origin
        response.headers["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS"
        response.headers["Access-Control-Allow-Headers"] = "Content-Type"
    return response


# Madagascar dispose de plusieurs gares routieres a Antananarivo, chacune dediee
# a un axe national (source: madacamp.com/Taxi-brousse, mada360.mg, lexpress.mg).
# Chaque circuit ci-dessous reflete cette repartition reelle plutot qu'une gare
# unique fictive desservant tout le pays.
CIRCUITS = {
    "rn7-sud": {
        "circuitId": "rn7-sud",
        "circuitName": "RN7 (Antananarivo - Toliara)",
        "roadNumber": "RN7",
        "departureStationName": "Fasan'ny Karana",
        "departureStationDistrict": "Sud (Andoharanofotsy)",
        "cities": [
            {"cityName": "Antananarivo", "price": 0},
            {"cityName": "Antsirabe", "price": 25000},
            {"cityName": "Ambositra", "price": 40000},
            {"cityName": "Fianarantsoa", "price": 60000},
            {"cityName": "Ihosy", "price": 90000},
            {"cityName": "Toliara", "price": 100000},
        ],
    },
    "rn2-est": {
        "circuitId": "rn2-est",
        "circuitName": "RN2 (Antananarivo - Toamasina)",
        "roadNumber": "RN2",
        "departureStationName": "Ampasampito",
        "departureStationDistrict": "Est",
        "cities": [
            {"cityName": "Antananarivo", "price": 0},
            {"cityName": "Moramanga", "price": 10000},
            {"cityName": "Brickaville", "price": 18000},
            {"cityName": "Toamasina", "price": 25000},
        ],
    },
    "rn4-nord": {
        "circuitId": "rn4-nord",
        "circuitName": "RN4 (Antananarivo - Mahajanga)",
        "roadNumber": "RN4",
        "departureStationName": "Ambodivona",
        "departureStationDistrict": "Nord",
        "cities": [
            {"cityName": "Antananarivo", "price": 0},
            {"cityName": "Maevatanana", "price": 35000},
            {"cityName": "Mahajanga", "price": 65000},
        ],
    },
}

DEFAULT_CIRCUIT_ID = "rn7-sud"

_reservations_db = []
_reservations_lock = threading.Lock()

MAX_PASSENGER_NAME_LEN = 100


def _circuit_summary(circuit):
    return {
        "circuitId": circuit["circuitId"],
        "circuitName": circuit["circuitName"],
        "roadNumber": circuit["roadNumber"],
        "departureStationName": circuit["departureStationName"],
        "departureStationDistrict": circuit["departureStationDistrict"],
    }


@app.route("/api/circuits", methods=["GET"])
def list_circuits():
    return jsonify([_circuit_summary(c) for c in CIRCUITS.values()])


@app.route("/api/circuits/<circuit_id>/route", methods=["GET"])
def get_circuit_route(circuit_id):
    circuit = CIRCUITS.get(circuit_id)
    if circuit is None:
        return jsonify({"status": "Error", "message": "Circuit tsy hita"}), 404
    return jsonify(circuit)


@app.route("/api/circuits/<circuit_id>/reserve", methods=["POST", "OPTIONS"])
def create_circuit_reservation(circuit_id):
    if request.method == "OPTIONS":
        return "", 204

    circuit = CIRCUITS.get(circuit_id)
    if circuit is None:
        return jsonify({"status": "Error", "message": "Circuit tsy hita"}), 404

    payload = request.get_json(silent=True)
    if not isinstance(payload, dict):
        return jsonify({"status": "Error", "message": "Corps de requête JSON invalide"}), 400

    passenger_name = payload.get("passengerName")
    days_in_advance = payload.get("daysInAdvance")
    destination_city = payload.get("destinationCity")

    if not isinstance(passenger_name, str) or not (0 < len(passenger_name.strip()) <= MAX_PASSENGER_NAME_LEN):
        return jsonify({"status": "Error", "message": "passengerName invalide"}), 400

    if not isinstance(days_in_advance, int) or isinstance(days_in_advance, bool) or not (1 <= days_in_advance <= 30):
        return jsonify({"status": "Error", "message": "Tsy mety ny andro nanaovana ny famandrihana"}), 400

    valid_city_names = {c["cityName"] for c in circuit["cities"]}
    if not isinstance(destination_city, str) or destination_city not in valid_city_names:
        return jsonify({"status": "Error", "message": "destinationCity invalide pour ce circuit"}), 400

    if destination_city == circuit["cities"][0]["cityName"]:
        return jsonify({"status": "Error", "message": "La destination ne peut pas etre la ville de depart"}), 400

    reservation = {
        "id": str(uuid.uuid4()),
        "circuitId": circuit_id,
        "passengerName": passenger_name.strip(),
        "daysInAdvance": days_in_advance,
        "destinationCity": destination_city,
        "status": "Confirmed",
    }

    with _reservations_lock:
        _reservations_db.append(reservation)

    return jsonify({"status": "Success", "message": "Voasoratra ny famandrihana", "data": reservation}), 201


# --- Alias retro-compatibles (circuit RN7 par defaut) ---

@app.route("/api/route", methods=["GET"])
def get_default_route():
    return get_circuit_route(DEFAULT_CIRCUIT_ID)


@app.route("/api/reserve", methods=["POST", "OPTIONS"])
def create_default_reservation():
    return create_circuit_reservation(DEFAULT_CIRCUIT_ID)


if __name__ == "__main__":
    debug_mode = os.environ.get("FLASK_DEBUG", "0") == "1"
    app.run(debug=debug_mode, host=os.environ.get("FLASK_HOST", "127.0.0.1"), port=int(os.environ.get("FLASK_PORT", 5000)))
