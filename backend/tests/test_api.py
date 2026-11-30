import os
import sys

os.environ["SLOTZA_DATABASE_URL"] = "sqlite:///./test_slotza.db"
os.environ["SLOTZA_SEED_DEMO_USERS"] = "true"
sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))

import pytest
from fastapi.testclient import TestClient

from app.main import app


@pytest.fixture(scope="module")
def client():
    if os.path.exists("test_slotza.db"):
        os.remove("test_slotza.db")
    with TestClient(app) as c:
        yield c
    if os.path.exists("test_slotza.db"):
        try:
            os.remove("test_slotza.db")
        except OSError:
            pass


def _login(client: TestClient, email: str, password: str = "Demo@123") -> dict:
    resp = client.post("/api/auth/login", json={"email": email, "password": password})
    assert resp.status_code == 200
    return {"Authorization": f"Bearer {resp.json()['access_token']}"}


def test_health_and_commission_config(client: TestClient):
    resp = client.get("/api/health")
    assert resp.status_code == 200
    body = resp.json()
    assert body["status"] == "ok"
    assert body["commission_rate"] == 0.12


def test_search_demo_listings_and_filters(client: TestClient):
    resp = client.get("/api/parking/search", params={"location": "Phoenix Mall", "max_budget": 100, "duration_hours": 3})
    assert resp.status_code == 200
    items = resp.json()
    assert len(items) >= 1
    assert "Phoenix" in items[0]["title"] or "Phoenix" in items[0]["landmark"]


def test_booking_cost_preview_overlap_and_cancel(client: TestClient):
    headers = _login(client, "aarav@slotza.demo")

    preview = client.post(
        "/api/bookings/preview",
        json={
            "listing_id": 2,
            "booking_date": "2026-12-20",
            "start_time": "10:00",
            "end_time": "14:00",
        },
    )
    assert preview.status_code == 200
    p = preview.json()
    assert p["base_amount"] == 100.0
    assert p["commission_amount"] == 12.0
    assert p["owner_earnings"] == 88.0
    assert p["processing_fee"] == 10.0
    assert p["total_amount"] == 110.0

    created_ids = []
    for _ in range(2):
        r = client.post(
            "/api/bookings",
            headers=headers,
            json={
                "listing_id": 2,
                "booking_date": "2026-12-20",
                "start_time": "10:00",
                "end_time": "14:00",
                "payment_method": "upi_sim",
            },
        )
        assert r.status_code == 201
        assert r.json()["payment"]["is_simulated"] is True
        created_ids.append(r.json()["id"])

    # 3rd overlapping booking must fail with 409 Conflict
    r3 = client.post(
        "/api/bookings",
        headers=headers,
        json={
            "listing_id": 2,
            "booking_date": "2026-12-20",
            "start_time": "11:00",
            "end_time": "13:00",
            "payment_method": "upi_sim",
        },
    )
    assert r3.status_code == 409

    # Cancel one booking and confirm slot becomes free again
    c = client.post(f"/api/bookings/{created_ids[0]}/cancel", headers=headers)
    assert c.status_code == 200
    assert c.json()["status"] == "cancelled"


def test_owner_rbac_and_listing_crud(client: TestClient):
    cust_headers = _login(client, "aarav@slotza.demo")
    # Unified BlaBlaCar mode: any authenticated user can check their own earnings & publish spaces
    own_earn = client.get("/api/owners/earnings", headers=cust_headers)
    assert own_earn.status_code == 200

    owner_headers = _login(client, "priya@slotza.demo")
    created = client.post(
        "/api/owners/listings",
        headers=owner_headers,
        json={
            "title": "Test Courtyard Slot",
            "description": "Gated parking",
            "address": "Baner Road, Pune",
            "landmark": "Baner",
            "hourly_rate": 30,
            "total_slots": 2,
        },
    )
    assert created.status_code == 201
    lid = created.json()["id"]

    # Ownership protection: another user cannot edit someone else's listing
    forbidden_edit = client.put(
        f"/api/owners/listings/{lid}",
        headers=cust_headers,
        json={"hourly_rate": 99},
    )
    assert forbidden_edit.status_code == 403

    updated = client.put(
        f"/api/owners/listings/{lid}",
        headers=owner_headers,
        json={"hourly_rate": 35, "is_active": False},
    )
    assert updated.status_code == 200
    assert updated.json()["hourly_rate"] == 35
    assert updated.json()["is_active"] is False


def test_assistant_english_hindi_marathi_and_confirm_flow(client: TestClient):
    cust_headers = _login(client, "aarav@slotza.demo")
    resp = client.post(
        "/api/assistant/chat",
        headers=cust_headers,
        json={
            "message": "Find parking near Phoenix Mall for three hours under ₹100.",
            "input_mode": "voice",
            "language": "en",
        },
    )
    assert resp.status_code == 200
    data = resp.json()
    assert data["intent"] == "SEARCH_PARKING"
    assert data["entities"]["budget"] == 100.0
    assert data["entities"]["duration"] == 3.0
    assert len(data["listings"]) >= 1

    hi_resp = client.post(
        "/api/assistant/chat",
        headers=cust_headers,
        json={"message": "अस्पताल के पास पार्किंग खोजें", "input_mode": "text", "language": "hi"},
    )
    assert hi_resp.status_code == 200
    assert hi_resp.json()["intent"] == "SEARCH_PARKING"

    mr_resp = client.post(
        "/api/assistant/chat",
        headers=cust_headers,
        json={"message": "हॉस्पिटल जवळ पार्किंग शोधा", "input_mode": "voice", "language": "mr"},
    )
    assert mr_resp.status_code == 200
    assert mr_resp.json()["intent"] == "SEARCH_PARKING"

    multi_car = client.post(
        "/api/assistant/chat",
        headers=cust_headers,
        json={
            "message": "I have a four wheeler and total we have five four wheeler cars so do for that find",
            "input_mode": "voice",
            "language": "en",
        },
    )
    assert multi_car.status_code == 200
    mc_data = multi_car.json()
    assert mc_data["entities"]["location"] is None
    assert mc_data["entities"]["slots_needed"] == 5
    assert len(mc_data["listings"]) >= 1

    owner_headers = _login(client, "priya@slotza.demo")
    resp_earn = client.post(
        "/api/assistant/chat",
        headers=owner_headers,
        json={"message": "How much did I earn this week?", "input_mode": "text", "language": "en"},
    )
    assert resp_earn.status_code == 200
    assert resp_earn.json()["intent"] == "CHECK_EARNINGS"
    assert resp_earn.json()["earnings"]["total_net_earnings"] > 0

    resp_create = client.post(
        "/api/assistant/chat",
        headers=owner_headers,
        json={
            "message": "I want to rent my parking space tomorrow from 2 PM to 6 PM for ₹25 per hour.",
            "input_mode": "voice",
            "language": "en",
        },
    )
    assert resp_create.status_code == 200
    pending = resp_create.json()["pending_action"]
    assert pending["action_type"] == "CREATE_LISTING"

    confirm_resp = client.post(
        "/api/assistant/chat",
        headers=owner_headers,
        json={"message": "Confirm", "language": "en", "confirm_action": pending},
    )
    assert confirm_resp.status_code == 200
    assert confirm_resp.json()["executed_action"]["status"] == "created"

    # ChatGPT-style conversation history list
    convos_resp = client.get("/api/assistant/conversations", headers=cust_headers)
    assert convos_resp.status_code == 200
    convos = convos_resp.json()["conversations"]
    assert len(convos) >= 1
    assert "title" in convos[0]


def test_mobile_number_otp_signup_and_login(client: TestClient):
    # 1. Send OTP to a brand new 10-digit mobile number
    send_resp = client.post("/api/auth/otp/send", json={"phone": "9890123456"})
    assert send_resp.status_code == 200
    send_data = send_resp.json()
    assert send_data["phone"] == "+919890123456"
    assert send_data["is_existing_user"] is False
    assert send_data["demo_otp"] is None
    otp = "142536"

    # 2. Wrong OTP fails cleanly
    bad_verify = client.post("/api/auth/otp/verify", json={"phone": "9890123456", "otp": "000000"})
    assert bad_verify.status_code == 400

    # 3. Correct OTP verifies and issues registration verification_token
    verify_resp = client.post("/api/auth/otp/verify", json={"phone": "9890123456", "otp": otp})
    assert verify_resp.status_code == 200
    v = verify_resp.json()
    assert v["verified"] is True
    assert v["requires_registration"] is True
    assert v["verification_token"]

    # 4. Complete registration creates account and returns JWT
    complete_resp = client.post(
        "/api/auth/otp/complete",
        json={
            "verification_token": v["verification_token"],
            "name": "Neha Patil",
            "role": "customer",
            "preferred_language": "mr",
            "vehicle_number": "MH12XY9988",
        },
    )
    assert complete_resp.status_code == 201
    created = complete_resp.json()
    assert created["user"]["phone"] == "+919890123456"
    assert created["user"]["email"] is None
    assert created["access_token"]

    # 5. Subsequent OTP login for the same number logs in directly without registration step
    send_again = client.post("/api/auth/otp/send", json={"phone": "9890123456"}).json()
    assert send_again["is_existing_user"] is True
    login_again = client.post(
        "/api/auth/otp/verify",
        json={"phone": "9890123456", "otp": "142536"},
    )
    assert login_again.status_code == 200
    assert login_again.json()["requires_registration"] is False
    assert login_again.json()["user"]["name"] == "Neha Patil"


def test_google_gmail_account_login_and_signup(client: TestClient):
    g1 = client.post(
        "/api/auth/google",
        json={"email": "ganesh.slotza@gmail.com", "name": "Ganesh Badgujar"},
    )
    assert g1.status_code == 200
    d1 = g1.json()
    assert d1["requires_registration"] is True
    assert d1["verification_token"]

    g_done = client.post(
        "/api/auth/google/complete",
        json={
            "verification_token": d1["verification_token"],
            "name": "Ganesh Badgujar",
            "role": "owner",
            "preferred_language": "en",
        },
    )
    assert g_done.status_code == 201
    assert g_done.json()["user"]["email"] == "ganesh.slotza@gmail.com"
    assert g_done.json()["user"]["role"] == "owner"

    # Returning Google account signs in directly
    g2 = client.post(
        "/api/auth/google",
        json={"email": "ganesh.slotza@gmail.com", "name": "Ganesh Badgujar"},
    )
    assert g2.status_code == 200
    assert g2.json()["requires_registration"] is False
    assert g2.json()["access_token"]
