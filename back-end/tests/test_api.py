import app as app_module


def reserve(client, **overrides):
    payload = {"passengerName": "Rakoto", "daysInAdvance": 3, "destinationCity": "Antsirabe"}
    payload.update(overrides)
    return client.post("/api/circuits/rn7-sud/reserve", json=payload)


def test_list_circuits(client):
    response = client.get("/api/circuits")
    assert response.status_code == 200
    ids = {c["circuitId"] for c in response.get_json()}
    assert {"rn7-sud", "rn2-est", "rn4-nord", "rn13-tolagnaro"} <= ids


def test_route_known_and_unknown(client):
    assert client.get("/api/circuits/rn2-est/route").status_code == 200
    assert client.get("/api/circuits/inconnu/route").status_code == 404


def test_reservation_success_returns_price(client):
    response = reserve(client)
    assert response.status_code == 201
    data = response.get_json()["data"]
    assert data["destinationCity"] == "Antsirabe"
    assert data["ticketPriceAriary"] == 25000


def test_reservation_rejects_invalid_days(client):
    assert reserve(client, daysInAdvance=0).status_code == 400
    assert reserve(client, daysInAdvance=31).status_code == 400
    assert reserve(client, daysInAdvance=True).status_code == 400


def test_reservation_rejects_invalid_city_and_departure(client):
    assert reserve(client, destinationCity="Paris").status_code == 400
    assert reserve(client, destinationCity="Antananarivo").status_code == 400


def test_reservation_rejects_invalid_name(client):
    assert reserve(client, passengerName="   ").status_code == 400
    assert reserve(client, passengerName="x" * 101).status_code == 400


def test_reservation_rate_limit(client):
    for _ in range(5):
        assert reserve(client).status_code == 201
    assert reserve(client).status_code == 429


def test_cors_only_for_allowed_origin(client):
    allowed = client.get("/api/circuits", headers={"Origin": "http://localhost:8000"})
    assert allowed.headers.get("Access-Control-Allow-Origin") == "http://localhost:8000"
    assert allowed.headers.get("Vary") == "Origin"
    denied = client.get("/api/circuits", headers={"Origin": "http://evil.example"})
    assert "Access-Control-Allow-Origin" not in denied.headers


def test_health(client):
    response = client.get("/api/health")
    assert response.status_code == 200
    assert response.get_json()["database"] == "up"


def test_rate_limit_purge_removes_stale_entries():
    app_module._rate_limit_hits.clear()
    app_module._rate_limit_hits["1.1.1.1"] = [0.0]
    app_module._purge_rate_limit_hits(1000.0)
    assert "1.1.1.1" not in app_module._rate_limit_hits


def test_reservation_capacity_per_departure(client):
    for index in range(18):
        app_module._rate_limit_hits.clear()
        assert reserve(client, passengerName=f"Passager{index}").status_code == 201
    app_module._rate_limit_hits.clear()
    assert reserve(client).status_code == 409
    app_module._rate_limit_hits.clear()
    assert reserve(client, daysInAdvance=4).status_code == 201
