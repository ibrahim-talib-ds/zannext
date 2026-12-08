# ZanNext API

FastAPI service for the ZanNext marketplace. PostgreSQL is the application data source; Flutter clients communicate through this API and do not connect directly to the database.

## Run locally

```bash
cd services/api
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env  # only for a new local setup; keep the real .env private
uvicorn main:app --host 127.0.0.1 --port 8000 --reload
```

The normal workstation service is managed by the user-level systemd unit `local-zannext-backend`.

## Tests

```bash
pip install -r requirements-dev.txt
python -m compileall -q .
python -m unittest discover -s tests -v
python generate_api_reference.py --check
```

## Database setup and migrations

- `migrations/000_baseline.sql` is the schema-only baseline captured from the inspected live database before the hardening migrations.
- For an empty database, create the database and configure `.env`, then run `python bootstrap_db.py`. The script refuses to run when public tables already exist.
- For an existing database, run `python migrate.py` to apply unapplied SQL migrations in filename order. Each migration runs in a single transaction and is recorded in `schema_migrations`.
- `apps/mobile/migration/schema.sql` is an older, incomplete 14-table migration artifact. Do not use it as the current database baseline.

Back up the database before schema changes. Keep backups outside the Git workspace and restrict file permissions.

## Modules

- `main.py` — FastAPI routes, request models, and business rules.
- `config.py` — environment-backed application settings.
- `db.py` — bounded psycopg connection pool.
- `security.py` — Argon2 password hashing and JWT helpers.
- `deps.py` — authentication and authorization dependencies.
- `migrations/` — schema baseline and versioned SQL changes.
- `migrate.py` / `bootstrap_db.py` — migration and new-database setup tools.
- `generate_api_reference.py` — generates `API.md` from the live OpenAPI schema.
- `tests/` — API authorization and regression tests.
- `API.md` / `RUNBOOK.md` — endpoint and operations references.

## Current commerce scope

- Buyer cart CRUD is authenticated and stock-aware.
- Cart checkout creates one order per cart line, derives price and seller from PostgreSQL, reserves stock atomically, and clears the cart only after successful order creation.
- Cancellation restores the reserved quantity.
- Cash on delivery is the only enabled payment method. Card payments remain disabled until a server-authoritative provider and webhook verification are implemented.

## Security

All secrets belong in environment configuration, never in source control. The local database credential was removed from source and must be rotated before production because it was previously hardcoded. Configure a strong JWT secret, production CORS origins, HTTPS API URLs, and a production email provider before deployment.
