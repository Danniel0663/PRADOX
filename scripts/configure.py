"""Create local Compose credentials once."""
import os
from pathlib import Path
import secrets

root = Path(__file__).resolve().parents[1]
template = (root / ".env.example").read_text(encoding="utf-8")
try:
    descriptor = os.open(root / ".env", os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
except FileExistsError:
    print("Using the existing .env.")
else:
    with os.fdopen(descriptor, "w", encoding="utf-8") as config:
        config.write(template.replace("POSTGRES_PASSWORD=", "POSTGRES_PASSWORD=" + secrets.token_hex(24)))
    print("Created the local .env.")
