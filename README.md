# ZanNext

**ZanNext** is a marketplace and e-commerce platform built as one coordinated codebase: a Flutter application for mobile and web, a FastAPI backend, PostgreSQL persistence, and shared technical documentation.

![ZanNext logo](assets/brand/zannext-logo-1024.png)

## Repository structure

```text
zannext/
├── apps/
│   └── mobile/             # Flutter app: Android, iOS and responsive web
├── services/
│   └── api/                # FastAPI REST API and backend service
├── docs/
│   ├── architecture.md     # System architecture and request flows
│   ├── database.md         # Database entities, relationships and caveats
│   └── development.md      # Setup, commands and development workflow
├── assets/
│   └── brand/              # Shared brand assets
├── .gitignore
└── README.md
```

All application code and documentation live in this single repository. The `apps/mobile` app is designed to target phones and responsive desktop browsers; desktop web experience and responsive layout will be audited separately from mobile behavior.

## Technology stack

| Layer | Technology |
|---|---|
| Mobile and web client | Flutter / Dart |
| API | Python / FastAPI / Pydantic |
| Database | PostgreSQL |
| Authentication | API-managed JWT tokens and secure client-side storage |
| Notifications | API notification records and configured FCM / Cloudflare integration |

## Getting started

### Backend API

```bash
cd services/api
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
# Edit .env with local database and JWT settings before starting the API.
uvicorn main:app --reload --host 127.0.0.1 --port 8000
```

The local workstation currently runs the API through the `local-zannext-backend` user service. See [Development guide](docs/development.md) before changing the service or database configuration.

### Flutter client

```bash
cd apps/mobile
flutter pub get
flutter run -d chrome --dart-define=ZANNEXT_API_BASE_URL=http://localhost:8000
```

For Android emulators, use `--dart-define=ZANNEXT_API_BASE_URL=http://10.0.2.2:8000`; physical devices need the workstation's reachable LAN address. For production web, build with the HTTPS API origin using `--dart-define=ZANNEXT_API_BASE_URL=https://<your-api-domain>`.

## Documentation

- [System architecture](docs/architecture.md)
- [Database model](docs/database.md)
- [Development and operations](docs/development.md)
- [Initial engineering audit](docs/audit/initial-audit.md)

## Security and data safety

- Never commit `.env` files, `firebase-keys/`, service-account credentials, signing keys, database dumps, production data, or private tokens.
- Do not expose database credentials in source code. Use environment-based configuration and rotate any credential that was previously committed or shared.
- Treat the historical SQL migration as a reference until it is reconciled with the actual database schema.
- Review `git status` before every commit. Build outputs, virtual environments, logs, local databases and backups are excluded by `.gitignore`.

## Project quality work

The current engineering phase is a structured audit of the application: architecture, API contracts, authentication and authorization, database integrity, security, tests, performance, error handling, and responsive desktop web usability. The initial security, cart, review, and responsive-shell fixes are documented in [the engineering audit](docs/audit/initial-audit.md); production payment integration, email verification, secret rotation, SEO/domain configuration, full desktop journey QA, and additional end-to-end coverage remain open.
