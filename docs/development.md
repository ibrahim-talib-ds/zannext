# ZanNext — Development Guide

## Workspace layout

- Flutter client (Android, iOS and web): `apps/mobile`
- FastAPI service: `services/api`
- Architecture, database and operational docs: `docs/`

This is one Git repository. Run Git commands from the workspace root so client, API and documentation changes are reviewed together.

## Backend service

The local FastAPI service is managed by the user-level systemd unit `local-zannext-backend`.

```bash
systemctl --user status local-zannext-backend
systemctl --user restart local-zannext-backend
journalctl --user -u local-zannext-backend -f
curl http://127.0.0.1:8000/health
```

The workstation service uses the existing `services/api/.venv` environment. Do not delete or recreate it during ordinary source cleanup.

For a new environment:

```bash
cd services/api
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pip install -r requirements-dev.txt
cp .env.example .env
cp .env.migrations.example .env.migrations
# Edit both files. .env holds the restricted runtime account; .env.migrations holds the schema administrator.
chmod 600 .env .env.migrations
uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

The API reads JWT, email-provider and restricted PostgreSQL runtime settings from environment variables / `.env`. Schema-management commands alone read `.env.migrations` through `migration_config.py`; the API process does not load the administrator credentials. Keep both files owner-readable only (`chmod 600`). Database connection settings are assembled in `db.py` from Pydantic settings; credentials must never be hardcoded in source.

## Flutter client

```bash
cd apps/mobile
flutter pub get
flutter analyze --no-pub --no-fatal-infos
flutter test
flutter run -d chrome --dart-define=ZANNEXT_API_BASE_URL=http://localhost:8000

# Backend API tests
cd ../../services/api
.venv/bin/python -m unittest discover -s tests -v
```

For a desktop browser, use Chrome or `flutter run -d web-server --web-port 8080`. The workstation Android SDK is configured at `/home/ibrahim/Android/Sdk`; run `flutter doctor --android-licenses` if Android licenses remain outstanding.

The Flutter API URL is controlled by `ZANNEXT_API_BASE_URL` at build time. The CI workflow uses the reserved `https://api.invalid` origin strictly for compile validation; CI web builds are not deployable artifacts. A real production API domain and deployment configuration have not yet been selected. Examples: `flutter run -d chrome --dart-define=ZANNEXT_API_BASE_URL=http://localhost:8000`, Android emulator `--dart-define=ZANNEXT_API_BASE_URL=http://10.0.2.2:8000`, and production `flutter build web --release --dart-define=ZANNEXT_API_BASE_URL=https://api.example.com`. Configure `PUBLIC_WEB_URL` and comma-separated `CORS_ALLOWED_ORIGINS` in the API environment for password-reset links and production browser origins. Do not deploy with localhost defaults.

## Git workflow

```bash
git status --short --branch
git diff --check
git diff
```

Review the complete workspace diff before committing. Never force-push over shared history without a deliberate recovery plan.

## Configuration and secrets

- Copy `services/api/.env.example` to `services/api/.env` and `services/api/.env.migrations.example` to `services/api/.env.migrations`. Use the least-privilege `zannext_app` account for API runtime traffic and a separate schema administrator only for migrations.
- `.env`, Firebase service-account credentials, signing keys, database dumps, production data, local databases and build outputs are excluded by the root `.gitignore`.
- A database password was previously embedded in source code. It has been moved to the ignored local `.env`; rotate that database credential before production use because a source-embedded credential must be treated as exposed.
## Database safety

The SQL in `apps/mobile/migration/schema.sql` is a historical migration baseline. It is not a safe reset script and does not fully represent every table referenced by the current API. Back up the live database and reconcile the actual schema before any migration or destructive change.

## Firebase deployment boundary

There is one active Firebase config at `apps/mobile/firebase.json`. Its `functions` source is `apps/mobile/functions`, which contains the allowlisted image proxy used by Flutter Web. The active Firestore rules deny all client reads and writes because the application data path is FastAPI/PostgreSQL. The former permissive Firestore rules and old Stripe Functions are archived under `docs/legacy/`; do not deploy them.

After verifying the Firebase project, environment and image-host allowlist, deploy deliberately from `apps/mobile` with `firebase deploy --only functions,firestore:rules,hosting`. This command has not been run as part of the cleanup.

## Database migrations

For an existing database, run `cd services/api && python migrate.py`. For a brand-new empty database, create the database first, configure `.env`, then run `python bootstrap_db.py`; this loads `migrations/000_baseline.sql` and applies subsequent migrations. The bootstrap script refuses to run if public tables already exist.


## Commerce workflow

- Buyer cart endpoints are authenticated under `/cart` and `/cart/items`.
- Cart checkout creates one order per cart line, reserves stock in the same database transaction, and clears the cart only after all order rows are written.
- Cancellation restores the reserved quantity from `orders.total_items`.
- Cash on delivery is the only enabled payment option. The unused Flutter Stripe SDK and startup initialization have been removed; historical payment-sheet code is retained under `docs/legacy/flutter/stripe/` with its publishable test key redacted. Do not reintroduce card-entry fields or accept client-side card details until a server-authoritative payment provider, signed webhook verification, idempotency, and payment/order reconciliation are implemented.


## Backup and restore

The pre-hardening backup and a current post-migration snapshot are stored outside the repository in `ZanNext.archive/` with owner-only permissions. A full restore drill into a disposable database passed on 2026-12-08, followed by all three migrations. The live database was not modified by that drill.

This workstation's default `pg_restore` is version 16.15 and cannot read the PostgreSQL 18.6 custom-format backup. Use the matching client binary: `/usr/lib/postgresql/18/bin/pg_restore`. Use a PostgreSQL 18-compatible `pg_dump` for new custom-format backups. Do not store dumps in the Git workspace or commit them.

Automated encrypted backups, off-host retention, monitoring, and a recurring restore schedule are not yet configured; production launch remains blocked until they are.
