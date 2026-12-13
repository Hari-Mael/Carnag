import os
import threading
import time
import uuid

from flask import Flask, jsonify, request
from flask_sqlalchemy import SQLAlchemy
from sqlalchemy import CheckConstraint
from werkzeug.middleware.proxy_fix import ProxyFix

app = Flask(__name__)

app.config["MAX_CONTENT_LENGTH"] = 16 * 1024

if os.environ.get("CARNAG_TRUST_PROXY", "0") == "1":
    app.wsgi_app = ProxyFix(app.wsgi_app, x_for=1)

_DEBUG_MODE = os.environ.get("FLASK_DEBUG", "0") == "1"
_database_url = os.environ.get("CARNAG_DATABASE_URL")
if not _database_url:
    if not _DEBUG_MODE:
        raise RuntimeError("CARNAG_DATABASE_URL doit etre defini.")
    _database_url = os.environ.get("CARNAG_DEV_DATABASE_URL")
    if not _database_url:
        raise RuntimeError("CARNAG_DEV_DATABASE_URL doit etre defini en mode FLASK_DEBUG=1.")
app.config["SQLALCHEMY_DATABASE_URI"] = _database_url
app.config["SQLALCHEMY_ENGINE_OPTIONS"] = {"pool_pre_ping": True}
app.config["SQLALCHEMY_TRACK_MODIFICATIONS"] = False

db = SQLAlchemy(app)

ALLOWED_ORIGINS = os.environ.get("CARNAG_ALLOWED_ORIGINS", "http://localhost:8000").split(",")

_RATE_LIMIT_MAX_REQUESTS = 5
_RATE_LIMIT_WINDOW_SECONDS = 60
_RATE_LIMIT_MAX_TRACKED_IPS = 1000
_rate_limit_hits = {}
_rate_limit_lock = threading.Lock()


def _purge_rate_limit_hits(now):
    for ip in list(_rate_limit_hits):
        fresh = [t for t in _rate_limit_hits[ip] if now - t < _RATE_LIMIT_WINDOW_SECONDS]
        if fresh:
            _rate_limit_hits[ip] = fresh
        else:
            del _rate_limit_hits[ip]


def _is_rate_limited(client_ip):
    now = time.monotonic()
    with _rate_limit_lock:
        if len(_rate_limit_hits) > _RATE_LIMIT_MAX_TRACKED_IPS:
            _purge_rate_limit_hits(now)
        hits = [t for t in _rate_limit_hits.get(client_ip, []) if now - t < _RATE_LIMIT_WINDOW_SECONDS]
        if len(hits) >= _RATE_LIMIT_MAX_REQUESTS:
            _rate_limit_hits[client_ip] = hits
            return True
        hits.append(now)
        _rate_limit_hits[client_ip] = hits
        return False


@app.after_request
def add_security_headers(response):
    origin = request.headers.get("Origin")
    if origin in ALLOWED_ORIGINS:
        response.headers["Access-Control-Allow-Origin"] = origin
        response.headers["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS"
        response.headers["Access-Control-Allow-Headers"] = "Content-Type"
    response.headers["Vary"] = "Origin"
    response.headers["X-Content-Type-Options"] = "nosniff"
    return response


class Reservation(db.Model):
    __tablename__ = "reservations"
    __table_args__ = (
        CheckConstraint("days_in_advance >= 1 AND days_in_advance <= 30", name="ck_days_in_advance_range"),
    )

    id = db.Column(db.String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    circuit_id = db.Column(db.String(64), nullable=False, index=True)
    passenger_name = db.Column(db.String(100), nullable=False)
    days_in_advance = db.Column(db.Integer, nullable=False)
    destination_city = db.Column(db.String(120), nullable=False)
    status = db.Column(db.String(20), nullable=False, default="Confirmed")
    created_at = db.Column(db.DateTime, server_default=db.func.now(), nullable=False)

    def to_dict(self):
        return {
            "id": self.id,
            "circuitId": self.circuit_id,
            "passengerName": self.passenger_name,
            "daysInAdvance": self.days_in_advance,
            "destinationCity": self.destination_city,
            "status": self.status,
        }


CIRCUITS = {
    "rn7-sud": {
        "circuitId": "rn7-sud",
        "circuitName": "RN7 (Antananarivo - Toliara)",
        "roadNumber": "RN7",
        "departureStationName": "Fasan'ny Karana",
        "departureStationDistrict": "Sud (Andoharanofotsy)",
        "arrivalStationName": "Gare routière de Toliara",
        "cities": [
            {"cityName": "Antananarivo", "price": 0, "isOvernightStopover": False},
            {"cityName": "Antsirabe", "price": 25000, "isOvernightStopover": False},
            {"cityName": "Ambositra", "price": 40000, "isOvernightStopover": False},
            {"cityName": "Fianarantsoa", "price": 60000, "isOvernightStopover": False},
            {"cityName": "Ihosy", "price": 90000, "isOvernightStopover": False},
            {"cityName": "Toliara", "price": 100000, "isOvernightStopover": False},
        ],
    },
    "rn2-est": {
        "circuitId": "rn2-est",
        "circuitName": "RN2 (Antananarivo - Toamasina)",
        "roadNumber": "RN2",
        "departureStationName": "Ampasampito",
        "departureStationDistrict": "Est",
        "arrivalStationName": "Gare routière de Toamasina",
        "cities": [
            {"cityName": "Antananarivo", "price": 0, "isOvernightStopover": False},
            {"cityName": "Moramanga", "price": 10000, "isOvernightStopover": False},
            {"cityName": "Brickaville", "price": 18000, "isOvernightStopover": False},
            {"cityName": "Toamasina", "price": 25000, "isOvernightStopover": False},
        ],
    },
    "rn4-nord": {
        "circuitId": "rn4-nord",
        "circuitName": "RN4 (Antananarivo - Mahajanga)",
        "roadNumber": "RN4",
        "departureStationName": "Ambodivona",
        "departureStationDistrict": "Nord",
        "arrivalStationName": "Avenue du 14 Octobre 1960 (Mahajanga)",
        "cities": [
            {"cityName": "Antananarivo", "price": 0, "isOvernightStopover": False},
            {"cityName": "Maevatanana", "price": 35000, "isOvernightStopover": False},
            {"cityName": "Mahajanga", "price": 65000, "isOvernightStopover": False},
        ],
    },
    "rn13-tolagnaro": {
        "circuitId": "rn13-tolagnaro",
        "circuitName": "RN7 / RN13 (Antananarivo - Fort-Dauphin / Tolagnaro)",
        "roadNumber": "RN7 / RN13",
        "departureStationName": "Fasan'ny Karana",
        "departureStationDistrict": "Sud (Andoharanofotsy)",
        "arrivalStationName": "Gare routière de Tolagnaro",
        "cities": [
            {"cityName": "Antananarivo", "price": 0, "isOvernightStopover": False},
            {"cityName": "Fianarantsoa", "price": 60000, "isOvernightStopover": False},
            {"cityName": "Ihosy", "price": 90000, "isOvernightStopover": True},
            {"cityName": "Betroka", "price": 115000, "isOvernightStopover": True},
            {"cityName": "Ambovombe", "price": 135000, "isOvernightStopover": True},
            {"cityName": "Tolagnaro (Fort-Dauphin)", "price": 150000, "isOvernightStopover": False},
        ],
    },
}

DEFAULT_CIRCUIT_ID = "rn7-sud"

MAX_PASSENGER_NAME_LEN = 100
MAX_PASSENGERS_PER_DEPARTURE = 18
LOOPBACK_HOSTS = {"127.0.0.1", "localhost", "::1"}


def _circuit_summary(circuit):
    return {
        "circuitId": circuit["circuitId"],
        "circuitName": circuit["circuitName"],
        "roadNumber": circuit["roadNumber"],
        "departureStationName": circuit["departureStationName"],
        "departureStationDistrict": circuit["departureStationDistrict"],
        "arrivalStationName": circuit["arrivalStationName"],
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

    if _is_rate_limited(request.remote_addr):
        return jsonify({"status": "Error", "message": "Trop de tentatives, reessayez plus tard"}), 429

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

    departure_passenger_count = Reservation.query.filter_by(
        circuit_id=circuit_id,
        days_in_advance=days_in_advance,
        status="Confirmed",
    ).count()
    if departure_passenger_count >= MAX_PASSENGERS_PER_DEPARTURE:
        return jsonify({"status": "Error", "message": "Feno ny fiara ho an'io fandehan-dalana io"}), 409

    reservation = Reservation(
        circuit_id=circuit_id,
        passenger_name=passenger_name.strip(),
        days_in_advance=days_in_advance,
        destination_city=destination_city,
        status="Confirmed",
    )

    try:
        db.session.add(reservation)
        db.session.commit()
    except Exception:
        db.session.rollback()
        app.logger.exception("Echec de l'enregistrement de la reservation")
        return jsonify({"status": "Error", "message": "Erreur serveur, reessayez plus tard"}), 500

    ticket_price = next(c["price"] for c in circuit["cities"] if c["cityName"] == destination_city) - circuit["cities"][0]["price"]
    data = reservation.to_dict()
    data["ticketPriceAriary"] = ticket_price
    return jsonify({"status": "Success", "message": "Voasoratra ny famandrihana", "data": data}), 201


@app.route("/api/health", methods=["GET"])
def health_check():
    try:
        db.session.execute(db.text("SELECT 1"))
        return jsonify({"status": "ok", "database": "up"})
    except Exception:
        app.logger.exception("Echec du healthcheck base de donnees")
        return jsonify({"status": "degraded", "database": "down"}), 503


@app.route("/api/route", methods=["GET"])
def get_default_route():
    return get_circuit_route(DEFAULT_CIRCUIT_ID)


@app.route("/api/reserve", methods=["POST", "OPTIONS"])
def create_default_reservation():
    return create_circuit_reservation(DEFAULT_CIRCUIT_ID)


@app.cli.command("init-db")
def init_db_command():
    db.create_all()
    print("Tables creees (ou deja existantes).")


if __name__ == "__main__":
    host = os.environ.get("FLASK_HOST", "127.0.0.1")
    if _DEBUG_MODE and host not in LOOPBACK_HOSTS:
        raise SystemExit("FLASK_DEBUG=1 interdit avec un FLASK_HOST non local (debugger Werkzeug exposé).")
    app.run(debug=_DEBUG_MODE, host=host, port=int(os.environ.get("FLASK_PORT", 5000)))
