# ZanNext API — Operations Runbook

**Last updated:** 2026-12-08

This runbook contains operational commands only. Never store account passwords, API tokens, database credentials, recovery links, or service-account keys in this file or any other tracked document.

## Services

- API: user-level systemd unit `local-zannext-backend`
- PostgreSQL: local PostgreSQL service (confirm the exact unit name on the workstation)

## Daily operations

```bash
systemctl --user status local-zannext-backend
systemctl --user restart local-zannext-backend
journalctl --user -u local-zannext-backend -n 100 --no-pager
curl -fsS http://127.0.0.1:8000/health
```

`/health` is currently a liveness endpoint. It does not yet guarantee that PostgreSQL is ready; a separate readiness endpoint remains on the engineering backlog.

## Configuration and secrets

- Local secrets live in the ignored `services/api/.env` file.
- `.env.example` contains placeholders only and may be committed.
- Never paste credentials into chat, issue trackers, logs, README files, or runbooks.
- Rotate any credential that was previously committed, shared, or copied into a tracked file.
- Production requires a strong JWT secret, database credentials managed outside source control, HTTPS origins, restricted CORS, and restricted browser API keys.

## Database operations

Run commands from `services/api` with the virtual environment active.

```bash
# Inspect approximate table row counts
.venv/bin/python - <<'PY'
from config import settings
from psycopg import connect
with connect(host=settings.DB_HOST, port=settings.DB_PORT, dbname=settings.DB_NAME,
             user=settings.DB_USER, password=settings.DB_PASSWORD) as conn:
    with conn.cursor() as cur:
        cur.execute("SELECT relname, n_live_tup FROM pg_stat_user_tables ORDER BY relname")
        for row in cur.fetchall():
            print(row)
PY

# Apply pending migrations to an existing database
.venv/bin/python migrate.py

# Initialize a newly created, empty database (refuses non-empty databases)
.venv/bin/python bootstrap_db.py
```

Take a verified backup before migrations. Keep dumps outside the Git workspace with owner-only permissions. Do not use `pg_restore --clean` against the production database as a routine restore procedure; restore into a separate database first and verify the result.

## Backup and restore

No scheduled backup job is treated as verified until its timer/cron configuration, output, retention, and restore procedure have all been checked. The 2026-12-08 pre-migration snapshot is stored outside the repository in the local archive directory; it is not a substitute for an automated production backup policy.

Recommended backup command (run with credentials supplied through the environment, never on the command line):

```bash
pg_dump -Fc --no-owner --no-privileges -h "$DB_HOST" -p "$DB_PORT" \
  -U "$DB_USER" -d "$DB_NAME" -f /secure/backup/path/zannext.dump
chmod 600 /secure/backup/path/zannext.dump
```

Test restoration into a separate empty database before relying on a backup.

## Code release checks

```bash
cd services/api
.venv/bin/python -m compileall -q .
ZANNEXT_RUN_DB_INTEGRATION=1 .venv/bin/python -m unittest discover -s tests -v
.venv/bin/python generate_api_reference.py --check
```

After deploying code, restart the API service and verify `/health`, OpenAPI loading, protected-route behavior, and the relevant integration tests.

## Troubleshooting

```bash
journalctl --user -u local-zannext-backend -n 100 --no-pager
ss -ltnp | grep ':8000'
```

Do not print `.env`, database passwords, reset tokens, FCM tokens, or service-account JSON when troubleshooting.
