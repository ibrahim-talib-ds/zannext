"""Apply unapplied SQL migrations in filename order.

The baseline is loaded separately by bootstrap_db.py on a new, empty database.
Each incremental migration must record its version in schema_migrations.
"""
from __future__ import annotations

import os
import subprocess
from pathlib import Path

from config import settings
from migration_config import migration_db_user, migration_db_password
from psycopg import connect

MIGRATIONS = Path(__file__).parent / "migrations"


def connection_kwargs() -> dict:
    return {
        "host": settings.DB_HOST,
        "port": settings.DB_PORT,
        "dbname": settings.DB_NAME,
        "user": migration_db_user,
        "password": migration_db_password,
        "connect_timeout": 10,
    }


def psql_env() -> dict[str, str]:
    env = os.environ.copy()
    env["PGPASSWORD"] = migration_db_password
    return env


def main() -> None:
    with connect(**connection_kwargs()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                "CREATE TABLE IF NOT EXISTS schema_migrations ("
                "version text PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now())"
            )
            cur.execute("SELECT version FROM schema_migrations")
            applied = {row[0] for row in cur.fetchall()}

    for path in sorted(MIGRATIONS.glob("*.sql")):
        if path.name == "000_baseline.sql":
            continue
        version = path.stem
        if version in applied:
            print(f"SKIP {version} (already applied)")
            continue

        command = [
            "psql", "--no-psqlrc", "--single-transaction", "--set", "ON_ERROR_STOP=1",
            "--host", settings.DB_HOST,
            "--port", str(settings.DB_PORT),
            "--username", migration_db_user,
            "--dbname", settings.DB_NAME,
            "--file", str(path),
        ]
        subprocess.run(command, env=psql_env(), check=True)
        with connect(**connection_kwargs()) as conn:
            with conn.cursor() as cur:
                cur.execute(
                    "INSERT INTO schema_migrations (version) VALUES (%s) "
                    "ON CONFLICT (version) DO NOTHING",
                    (version,),
                )
        applied.add(version)
        print(f"APPLIED {version}")


if __name__ == "__main__":
    main()
