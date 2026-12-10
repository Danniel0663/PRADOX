"""Email/password identity through Firebase Identity Toolkit."""
import os
from typing import Annotated
from urllib.parse import urlencode

from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
import httpx

bearer = HTTPBearer(auto_error=False)


def firebase(action, payload):
    emulator = os.environ.get("FIREBASE_AUTH_EMULATOR_HOST")
    if emulator:
        base = f"http://{emulator}/identitytoolkit.googleapis.com"
        key = "local-demo-key"
    else:
        base = "https://identitytoolkit.googleapis.com"
        key = os.environ.get("FIREBASE_WEB_API_KEY")
        if not key:
            raise HTTPException(503, "Firebase no está configurado.")
    try:
        response = httpx.post(f"{base}/v1/accounts:{action}?{urlencode({'key': key})}",
                              json=payload, timeout=7)
        result = response.json()
    except (httpx.HTTPError, ValueError) as error:
        raise HTTPException(503, "Firebase no está disponible.") from error
    if response.status_code >= 500:
        raise HTTPException(503, "Firebase no está disponible.")
    if response.is_success:
        return result
    code = result.get("error", {}).get("message", "").split(" : ")[0]
    if code == "EMAIL_EXISTS":
        raise HTTPException(409, "Ya hay una cuenta con ese correo.")
    if code == "TOO_MANY_ATTEMPTS_TRY_LATER" or response.status_code == 429:
        raise HTTPException(429, "Espera antes de intentar nuevamente.")
    if action == "lookup":
        raise HTTPException(401, "Tu sesión expiró. Vuelve a iniciar sesión.")
    if action == "signUp":
        raise HTTPException(422, "Revisa el correo y la contraseña.")
    raise HTTPException(401, "Correo o contraseña incorrectos.")


def session(action, email, password):
    token = firebase(action, {"email": email, "password": password, "returnSecureToken": True})
    return {"token": token["idToken"], "email": token["email"]}


def current_uid(credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer)]):
    if not credentials or len(credentials.credentials) > 4096:
        raise HTTPException(401, "Inicia sesión para continuar.")
    users = firebase("lookup", {"idToken": credentials.credentials}).get("users", [])
    if len(users) != 1 or not users[0].get("localId") or users[0].get("disabled"):
        raise HTTPException(401, "Sesión inválida.")
    return users[0]["localId"]
