from flask import Flask, jsonify, request

app = Flask(__name__)

taxibrousse_data = {
    "routeName": "RN7 (Antananarivo - Toliara)",
    "departureStation": "Fasan'ny Karana",
    "cities": [
        {"cityName": "Antananarivo", "price": 0},
        {"cityName": "Antsirabe", "price": 25000},
        {"cityName": "Ambositra", "price": 40000},
        {"cityName": "Fianarantsoa", "price": 60000},
        {"cityName": "Ihosy", "price": 90000},
        {"cityName": "Toliara", "price": 120000}
    ]
}

reservations_db = []

@app.route('/api/route', methods=['GET'])
def get_route_info():
    return jsonify(taxibrousse_data)

@app.route('/api/reserve', methods=['POST'])
def create_reservation():
    data = request.json
    passenger_name = data.get('passengerName')
    days_in_advance = data.get('daysInAdvance')
    
    if 1 <= days_in_advance <= 30:
        reservation = {
            "passengerName": passenger_name,
            "daysInAdvance": days_in_advance,
            "status": "Confirmed"
        }
        reservations_db.append(reservation)
        return jsonify({"status": "Success", "message": "Voasoratra ny famandrihana", "data": reservation}), 201
    
    return jsonify({"status": "Error", "message": "Tsy mety ny andro nanaovana ny famandrihana"}), 400

if __name__ == '__main__':
    app.run(debug=True, port=5000)
