from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
import json
import os
import unittest
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from uuid import uuid4


BASE = os.getenv("PRADOX_TEST_URL")
PASSWORD = "habit-test-password"


def request(method, path, payload=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    body = json.dumps(payload).encode() if payload is not None else None
    request = Request(f"{BASE}/api{path}", data=body, method=method, headers=headers)
    try:
        with urlopen(request, timeout=20) as response:
            return response.status, json.load(response)
    except HTTPError as error:
        return error.code, json.load(error)


@unittest.skipUnless(BASE, "Run using a disposable Compose stack")
class ApiTest(unittest.TestCase):
    def user(self):
        credentials = {"email": f"check-{uuid4()}@example.test", "password": PASSWORD}
        status, account = request("POST", "/auth/register", credentials)
        self.assertEqual(status, 200, account)
        return credentials, account["token"]

    def test_firebase_auth_and_forged_bearer(self):
        credentials, _ = self.user()
        self.assertEqual(request("GET", "/ready"), (200, {"status": "ready"}))
        self.assertEqual(request("POST", "/auth/register", credentials)[0], 409)
        self.assertEqual(request("POST", "/auth/login", credentials)[0], 200)
        self.assertEqual(request("POST", "/auth/login", credentials | {"password": "incorrect"})[0], 401)
        self.assertEqual(request("GET", "/dashboard")[0], 401)
        self.assertEqual(request("GET", "/dashboard", token="invalid")[0], 401)
        code, response = request("POST", "/auth/login", {"email": "wrong", "password": "123"})
        self.assertEqual(code, 422)
        self.assertNotIn("123", json.dumps(response))

    def test_owned_habit_schedule_and_checkin(self):
        credentials, token = self.user()
        _, stranger = self.user()
        get = lambda suffix="": request("GET", "/dashboard" + suffix, token=token)[1]
        data = {"title": "Leer", "category": "learning", "weekdays": list(range(1, 8)), "reminder": "00:00"}
        self.assertEqual(request("POST", "/habits", data | {"weekdays": [1, 1]}, token)[0], 422)
        code, habit = request("POST", "/habits", data, token)
        self.assertEqual(code, 201, habit)
        identity = habit["id"]
        path = f"/habits/{identity}"
        dashboard = get()
        today = dashboard["today"]
        self.assertEqual(dashboard["stats"]["planned"], 1)
        self.assertEqual(dashboard["stats"]["done"], 0)
        self.assertEqual(dashboard["reminders"][0]["habit_id"], identity)
        self.assertEqual(request("GET", "/dashboard", token=stranger)[1]["habits"], [])
        self.assertEqual(request("PUT", path, data, stranger)[0], 404)
        self.assertEqual(request("POST", path + "/archive", token=stranger)[0], 404)
        read = f"/reminders/{identity}/{today}/read"
        self.assertEqual(request("PUT", read, token=stranger)[0], 404)
        self.assertEqual(request("PUT", read, token=token)[0], 200)
        self.assertTrue(get()["reminders"][0]["read"])
        tomorrow = date.fromisoformat(today) + timedelta(days=1)
        self.assertEqual(request("PUT", path + f"/completions/{tomorrow}", {"done": True}, token)[0], 409)
        check = path + f"/completions/{today}"
        with ThreadPoolExecutor(max_workers=2) as pool:
            attempts = list(pool.map(lambda _: request("PUT", check, {"done": True}, token)[0], range(2)))
        self.assertEqual(attempts, [200, 200])
        self.assertEqual(get()["stats"]["done"], 1)
        self.assertEqual(request("PUT", check, {"done": False}, token)[0], 200)
        self.assertEqual(get()["stats"]["done"], 0)
        self.assertEqual(request("PUT", check, {"done": True}, token)[0], 200)
        self.assertEqual(request("PUT", path, data | {"title": "Leer diez páginas"}, token)[0], 200)
        self.assertEqual(request("PUT", path, data | {"weekdays": [1]}, token)[0], 409)
        self.assertEqual(request("POST", path + "/archive", token=token)[0], 200)
        self.assertEqual(request("POST", path + "/archive", token=token)[0], 200)
        _, again = request("POST", "/auth/login", credentials)
        persisted = request("GET", "/dashboard?window=30", token=again["token"])[1]
        self.assertEqual(len(persisted["stats"]["days"]), 30)
        self.assertFalse(persisted["habits"])
        self.assertEqual(persisted["stats"]["done"], 1)

    def test_timezone_and_unscheduled_day(self):
        _, token = self.user()
        self.assertEqual(request("PUT", "/profile", {"zone": "No/Such_Zone"}, token)[0], 422)
        self.assertEqual(request("PUT", "/profile", {"zone": "UTC"}, token)[0], 200)
        dashboard = request("GET", "/dashboard", token=token)[1]
        self.assertEqual(dashboard["zone"], "UTC")
        today = dashboard["today"]
        other = date.fromisoformat(today).isoweekday() % 7 + 1
        code, habit = request("POST", "/habits", {
            "title": "Caminar", "category": "movement", "weekdays": [other],
        }, token)
        self.assertEqual(code, 201, habit)
        self.assertEqual(request("PUT", f"/habits/{habit['id']}/completions/{today}", {"done": True}, token)[0], 409)
