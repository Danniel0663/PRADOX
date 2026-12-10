from contextlib import contextmanager
import os
from pathlib import Path

import psycopg2
from psycopg2.extras import RealDictCursor, register_uuid

register_uuid()


@contextmanager
def transaction():
    connection = psycopg2.connect(
        host=os.environ.get("DB_HOST", "db"),
        dbname=os.environ["POSTGRES_DB"],
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        connect_timeout=4,
    )
    try:
        with connection, connection.cursor(cursor_factory=RealDictCursor) as cursor:
            yield cursor
    finally:
        connection.close()


def initialize():
    with transaction() as cursor:
        cursor.execute("SELECT pg_advisory_xact_lock(2242405)")
        cursor.execute(Path(__file__).with_name("schema.sql").read_text(encoding="utf-8"))
