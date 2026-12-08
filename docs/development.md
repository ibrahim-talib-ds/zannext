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
cp .env.example .env
# Edit .env with real local values before starting the service.
uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

The API reads JWT, email-provider and PostgreSQL settings from environment variables / `.env`. Database connection settings are assembled in `db.py` from Pydantic settings; credentials must never be hardcoded in source.

## Flutter client

```bash
cd apps/mobile
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

For a desktop browser, use Chrome or `flutter run -d web-server --web-port 8080`. The workstation Android SDK is configured at `/home/ibrahim/Android/Sdk`; run `flutter doctor --android-licenses` if Android licenses remain outstanding.

The API base URL currently has a source-level default in `apps/mobile/lib/services/api_client.dart`. Android emulators and physical devices need a host address reachable from that device. A later environment-configuration task should provide separate development, staging and production API endpoints.

## Git workflow

```bash
git status --short --branch
git diff --check
git diff
```

Review the complete workspace diff before committing. Never force-push over shared history without a deliberate recovery plan.

## Configuration and secrets

- Copy `services/api/.env.example` to `services/api/.env` and fill in local values.
- `.env`, Firebase service-account credentials, signing keys, database dumps, production data, local databases and build outputs are excluded by the root `.gitignore`.
- A database password was previously embedded in source code. It has been moved to the ignored local `.env`; rotate that database credential before production use because a source-embedded credential must be treated as exposed.
- The Flutter API URL is currently a source constant; make it build/environment configurable before multi-environment deployment.

## Database safety

The SQL in `apps/mobile/migration/schema.sql` is a historical migration baseline. It is not a safe reset script and does not fully represent every table referenced by the current API. Back up the live database and reconcile the actual schema before any migration or destructive change.
