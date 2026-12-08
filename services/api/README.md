# ZanNext API

FastAPI service for the ZanNext Flutter marketplace client.

## Run locally

```bash
source .venv/bin/activate
python -m uvicorn main:app --host 127.0.0.1 --port 8000 --reload
```

The normal workstation service is managed through `systemctl --user` as `local-zannext-backend`.

## Modules

- `main.py` — FastAPI application, routes, request models, and SQL operations.
- `config.py` — environment-backed application settings.
- `db.py` — PostgreSQL connection pool.
- `security.py` — password hashing and JWT helpers.
- `deps.py` — shared request dependencies and authentication helpers.
- `API.md` — endpoint reference.
- `RUNBOOK.md` — operational notes.

## Configuration

The application expects environment settings such as `JWT_SECRET`. Database connection configuration is currently hardcoded in `db.py` and is scheduled for remediation; do not deploy this configuration as-is.

## Database

PostgreSQL is the persistent store. The historical migration baseline is in the sibling Flutter repository at `../../apps/mobile/migration/schema.sql` relative to the workspace root; consult the workspace-level `docs/database.md` before applying any migration.
