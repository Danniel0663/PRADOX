"""Verify account and check-in persistence across a stop/start of a test stack."""
import json
import os
import subprocess
from urllib.request import Request, urlopen
from uuid import uuid4


def request(base, path, method="GET", data=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    body = json.dumps(data).encode() if data is not None else None
    with urlopen(Request(base + "/api" + path, data=body, headers=headers, method=method), timeout=20) as response:
        return json.load(response)


def main():
    base = os.environ["PRADOX_TEST_URL"]
    credentials = {"email": f"persist-{uuid4()}@example.test", "password": uuid4().hex}
    first = request(base, "/auth/register", "POST", credentials)["token"]
    habit = request(base, "/habits", "POST", {
        "title": "Habit for persistence check", "category": "learning", "weekdays": list(range(1, 8)),
    }, first)
    request(base, f"/habits/{habit['id']}/completions/{habit['starts']}", "PUT", {"done": True}, first)
    try:
        subprocess.run(["docker", "compose", "stop"], check=True)
    finally:
        subprocess.run(["docker", "compose", "up", "-d", "--no-build", "--wait", "--wait-timeout", "90"], check=True)
    renewed = request(base, "/auth/login", "POST", credentials)["token"]
    dashboard = request(base, "/dashboard?window=7", token=renewed)
    if len(dashboard["habits"]) != 1 or dashboard["habits"][0]["id"] != habit["id"] or dashboard["stats"]["done"] != 1:
        raise RuntimeError("Account or history did not survive Compose restart.")
    print("Account and check-in persisted through a full Compose restart.")


if __name__ == "__main__":
    main()
