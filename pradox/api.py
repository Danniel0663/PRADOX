from contextlib import asynccontextmanager
from datetime import date, datetime, time
from pathlib import Path
from typing import Annotated, Literal
from uuid import UUID, uuid4
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from fastapi import Depends, FastAPI, HTTPException, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from fastapi.staticfiles import StaticFiles
import psycopg2
from pydantic import BaseModel, ConfigDict, Field, StringConstraints, field_validator

from .auth import current_uid, session
from .db import initialize, transaction
from .metrics import recommendations, scheduled, summarize


@asynccontextmanager
async def lifespan(app):
    initialize()
    yield


app = FastAPI(title="PRADOX", version="1.0.0", docs_url="/api/docs", openapi_url="/api/openapi.json",
              redoc_url=None, lifespan=lifespan)
UID = Annotated[str, Depends(current_uid)]
FIELDS = "id,title,category,weekdays,reminder,starts,archived"


class Payload(BaseModel):
    model_config = ConfigDict(extra="forbid")


class Credentials(Payload):
    email: Annotated[str, StringConstraints(strip_whitespace=True, min_length=3, max_length=254,
                                           pattern=r"^[^ @]+@[^ @]+\.[^ @]+$")]
    password: Annotated[str, StringConstraints(min_length=6, max_length=128)]


class Habit(Payload):
    title: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=70)]
    category: Literal["wellness", "learning", "movement", "routine"]
    weekdays: Annotated[list[Annotated[int, Field(strict=True, ge=1, le=7)]], Field(min_length=1, max_length=7)]
    reminder: time | None = None

    @field_validator("weekdays")
    @classmethod
    def unique_weekdays(cls, value):
        if len(set(value)) != len(value):
            raise ValueError("Selecciona días distintos.")
        return sorted(value)

    @field_validator("reminder")
    @classmethod
    def local_minute(cls, value):
        if value and (value.tzinfo is not None or value.second or value.microsecond):
            raise ValueError("Indica una hora local en formato HH:MM.")
        return value


class Completion(Payload):
    done: Annotated[bool, Field(strict=True)]


class Zone(Payload):
    zone: Annotated[str, StringConstraints(min_length=1, max_length=80)]


@app.exception_handler(RequestValidationError)
async def validation_error(request: Request, error: RequestValidationError):
    return JSONResponse(status_code=422, content={"detail": "Revisa los campos ingresados."})


@app.exception_handler(psycopg2.Error)
async def database_error(request: Request, error: psycopg2.Error):
    return JSONResponse(status_code=503, content={"detail": "El historial no está disponible."})


def clock(cursor, uid):
    cursor.execute("INSERT INTO profiles(uid) VALUES (%s) ON CONFLICT DO NOTHING", (uid,))
    cursor.execute("SELECT zone FROM profiles WHERE uid=%s", (uid,))
    zone = cursor.fetchone()["zone"]
    return datetime.now(ZoneInfo(zone)), zone


def find_habit(cursor, uid, habit_id, lock=False):
    cursor.execute(f"SELECT {FIELDS} FROM habits WHERE uid=%s AND id=%s" + (" FOR UPDATE" if lock else ""),
                   (uid, habit_id))
    if not (row := cursor.fetchone()):
        raise HTTPException(404, "El hábito no existe.")
    return row


@app.get("/api/ready")
def ready():
    with transaction() as cursor:
        cursor.execute("SELECT 1 FROM habits LIMIT 1")
    return {"status": "ready"}


@app.post("/api/auth/{action}")
def authenticate(action: Literal["register", "login"], value: Credentials):
    return session("signUp" if action == "register" else "signInWithPassword", value.email, value.password)


@app.put("/api/profile")
def set_zone(value: Zone, uid: UID):
    try:
        ZoneInfo(value.zone)
    except (ZoneInfoNotFoundError, ValueError):
        raise HTTPException(422, "Usa una zona horaria válida, como America/Bogota.") from None
    with transaction() as cursor:
        cursor.execute("""INSERT INTO profiles(uid,zone) VALUES(%s,%s)
                          ON CONFLICT(uid) DO UPDATE SET zone=EXCLUDED.zone""", (uid, value.zone))
    return {"zone": value.zone}


@app.post("/api/habits", status_code=201)
def create_habit(value: Habit, uid: UID):
    with transaction() as cursor:
        now, _ = clock(cursor, uid)
        cursor.execute(f"""INSERT INTO habits(id,uid,title,category,weekdays,reminder,starts)
                           VALUES(%s,%s,%s,%s,%s,%s,%s) RETURNING {FIELDS}""",
                       (uuid4(), uid, value.title, value.category, value.weekdays, value.reminder, now.date()))
        return cursor.fetchone()


@app.put("/api/habits/{habit_id}")
def edit_habit(habit_id: UUID, value: Habit, uid: UID):
    with transaction() as cursor:
        habit = find_habit(cursor, uid, habit_id, lock=True)
        if habit["archived"]:
            raise HTTPException(409, "El hábito está archivado.")
        cursor.execute(f"UPDATE habits SET title=%s,category=%s,reminder=%s WHERE id=%s RETURNING {FIELDS}",
                       (value.title, value.category, value.reminder, habit_id))
        if value.weekdays != habit["weekdays"]:
            raise HTTPException(409, "Para cambiar los días, archiva el hábito y crea uno nuevo.")
        return cursor.fetchone()


@app.post("/api/habits/{habit_id}/archive")
def archive_habit(habit_id: UUID, uid: UID):
    with transaction() as cursor:
        now, _ = clock(cursor, uid)
        habit = find_habit(cursor, uid, habit_id, lock=True)
        if habit["archived"] is None:
            cursor.execute("UPDATE habits SET archived=%s WHERE id=%s", (max(now.date(), habit["starts"]), habit_id))
    return {"archived": True}


@app.put("/api/habits/{habit_id}/completions/{day}")
def set_completion(habit_id: UUID, day: date, value: Completion, uid: UID):
    with transaction() as cursor:
        now, _ = clock(cursor, uid)
        habit = find_habit(cursor, uid, habit_id, lock=True)
        if day > now.date() or not scheduled(habit, day) or habit["archived"] is not None:
            raise HTTPException(409, "La fecha no está disponible para ese hábito.")
        if value.done:
            cursor.execute("INSERT INTO completions(habit_id,day) VALUES(%s,%s) ON CONFLICT DO NOTHING",
                           (habit_id, day))
            cursor.execute("UPDATE reminders SET read=true WHERE habit_id=%s AND day=%s", (habit_id, day))
        else:
            cursor.execute("DELETE FROM completions WHERE habit_id=%s AND day=%s", (habit_id, day))
    return {"day": day, "done": value.done}


@app.get("/api/dashboard")
def dashboard(uid: UID, window: Literal["7", "30"] = "7"):
    with transaction() as cursor:
        now, zone = clock(cursor, uid)
        today = now.date()
        cursor.execute(f"SELECT {FIELDS} FROM habits WHERE uid=%s ORDER BY starts,id", (uid,))
        habits = cursor.fetchall()
        cursor.execute("SELECT habit_id,day FROM completions JOIN habits ON id=habit_id WHERE uid=%s", (uid,))
        history = {}
        for row in cursor.fetchall():
            history.setdefault(row["habit_id"], set()).add(row["day"])
        active = [habit for habit in habits if habit["archived"] is None]
        cursor.execute("""
            INSERT INTO reminders(habit_id,day)
            SELECT id,%s FROM habits h WHERE uid=%s AND archived IS NULL AND starts<=%s
              AND %s=ANY(weekdays) AND reminder<=%s
              AND NOT EXISTS (SELECT 1 FROM completions c WHERE c.habit_id=h.id AND c.day=%s)
            ON CONFLICT DO NOTHING
        """, (today, uid, today, today.isoweekday(), now.time(), today))
        cursor.execute("""
            SELECT h.id AS habit_id,h.title,r.day,r.read FROM reminders r
            JOIN habits h ON h.id=r.habit_id WHERE h.uid=%s AND h.archived IS NULL AND h.reminder IS NOT NULL
            ORDER BY day DESC,h.id LIMIT 30
        """, (uid,))
        inbox = cursor.fetchall()
    report = summarize(habits, history, today, int(window))
    week = report if window == "7" else summarize(habits, history, today, 7)
    return {"today": today, "zone": zone, "habits": [
        dict(habit, scheduled_today=scheduled(habit, today), done_today=today in history.get(habit["id"], set()))
        for habit in active
    ], "stats": report, "reminders": inbox, "recommendations": recommendations(week)}


@app.put("/api/reminders/{habit_id}/{day}/read")
def read_reminder(habit_id: UUID, day: date, uid: UID):
    with transaction() as cursor:
        find_habit(cursor, uid, habit_id)
        cursor.execute("UPDATE reminders SET read=true WHERE habit_id=%s AND day=%s", (habit_id, day))
        if not cursor.rowcount:
            raise HTTPException(404, "El recordatorio no existe.")
    return {"read": True}


web = Path("/site")
if web.is_dir():
    app.mount("/", StaticFiles(directory=web, html=True), name="app")
