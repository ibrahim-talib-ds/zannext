"""Initialize an empty PostgreSQL database from the captured live-schema baseline."""
from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

from config import settings
from migration_config import migration_db_user, migration_db_password
from psycopg import connect

BASELINE = Path(__file__).parent / "migrations" / "000_baseline.sql"


def main() -> None:
    with connect(
        host=settings.DB_HOST,
        port=settings.DB_PORT,
        dbname=settings.DB_NAME,
        user=migration_db_user,
        password=migration_db_password,
        connect_timeout=10,
    ) as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT count(*) FROM information_schema.tables "
                "WHERE table_schema='public' AND table_type='BASE TABLE'"
            )
            table_count = cur.fetchone()[0]
    if table_count:
        raise SystemExit(
            f"Refusing to bootstrap a non-empty database ({table_count} public tables). "
            "Use migrate.py for an existing database."
        )

    env = os.environ.copy()
    env["PGPASSWORD"] = migration_db_password
    command = [
        "psql", "--no-psqlrc", "--single-transaction", "--set", "ON_ERROR_STOP=1",
        "--host", settings.DB_HOST,
        "--port", str(settings.DB_PORT),
        "--username", migration_db_user,
        "--dbname", settings.DB_NAME,
        "--file", str(BASELINE),
    ]
    subprocess.run(command, env=env, check=True)
    subprocess.run([sys.executable, str(Path(__file__).parent / "migrate.py")], check=True)
    print("Database bootstrap completed.")


if __name__ == "__main__":
    main()
