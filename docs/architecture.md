# ZanNext — System Architecture

## 1. System overview

ZanNext is a client/server e-commerce application. The Flutter application is the user interface; the FastAPI service owns application APIs and communicates with PostgreSQL. External integrations are used for push delivery and other configured services.

```mermaid
flowchart TD
    U[Buyer / Seller / Admin] --> APP[Flutter mobile and web app\napps/mobile]
    APP -->|HTTPS / JSON + JWT| API[FastAPI REST API\nservices/api]
    API -->|psycopg connection pool| DB[(PostgreSQL\nzannext)]
    API --> AUTH[JWT token utilities]
    API --> MAIL[Resend email API\noptional configuration]
    API --> PUSH[Cloudflare Worker]
    PUSH --> FCM[Firebase Cloud Messaging]
    APP --> SEC[Platform secure token storage]
```

The diagram shows integration points found in the source. Optional integrations may be disabled when their environment settings are absent.

## 2. Component responsibilities

### Mobile client — `apps/mobile`

- Flutter / Dart application for buyer, seller, and administrator workflows.
- `lib/services/api_client.dart` centralizes HTTP requests, JSON parsing, bearer-token attachment, and refresh-on-401 behavior.
- `flutter_secure_storage` stores the access and refresh tokens on supported platforms.
- `lib/repositories/` contains repository-level data access used by screens and features.
- `lib/backend/` contains compatibility types and legacy Firestore-shaped helpers. Its source comments identify many query helpers as stubs; it should not be mistaken for the active database implementation.

### API service — `services/api`

- `main.py` defines FastAPI routes and request/response models.
- `config.py` loads settings from environment variables / `.env` using Pydantic Settings.
- `security.py` contains password hashing and token helpers.
- `db.py` creates a PostgreSQL connection pool and exposes request-level connections.
- `deps.py` contains shared dependencies such as current-user authentication.
- `API.md` and `RUNBOOK.md` contain additional API and operations notes.

### Database — PostgreSQL

PostgreSQL is the persistent store for users, products, orders, chats, messages, reviews, addresses, wishlists, notifications, support conversations, and related data. See [database.md](database.md) for the relationship model.

## 3. Main request lifecycle

1. A user interacts with a Flutter screen.
2. The feature/repository calls `ApiClient`.
3. `ApiClient` sends an HTTP request to the configured API base URL, attaching a bearer access token when authentication is enabled.
4. FastAPI validates the request and resolves the current user for protected operations.
5. The route executes SQL through the shared psycopg connection pool.
6. PostgreSQL returns rows; the API serializes the response as JSON.
7. The Flutter client maps the response into feature models and updates the UI.
8. If a protected request receives HTTP 401, the client attempts `/auth/refresh` once and retries the original request when refresh succeeds.

## 4. Authentication and security boundaries

- Password hashing and JWT creation/validation are implemented in the API service.
- The mobile client stores access and refresh tokens using platform secure storage.
- Protected API routes should enforce identity and role/ownership checks server-side; client-side visibility is not an authorization boundary.
- Secrets must be supplied through environment configuration, not source files.
- The current database connection module still contains a hardcoded connection string. This is a known security defect and must be replaced with environment-backed configuration before any deployment or repository publication.
- The API has local-development CORS allowances. Production origins and deployment network policy must be explicitly restricted before release.

## 5. Legacy migration boundary

The Flutter codebase originated with Firebase/Firestore. Compatibility modules and generated Firebase-shaped model files remain in the tree so older imports continue to compile. `lib/backend/backend.dart` documents many Firestore query helpers as stubs and points to repositories for live Postgres/FastAPI data access. Firebase-related folders and configuration files still exist in the mobile repository; each must be traced before removal because push notifications and migration compatibility may still depend on selected pieces.

## 6. Git and deployment boundaries

- `apps/mobile` is a standalone Git repository with its own GitHub remote.
- `services/api` is a separate standalone Git repository with its own GitHub remote.
- The workspace root is not a Git repository.
- A local folder rename does not rename either GitHub repository and does not change the commit history.
- Commit and push the two repositories independently. Root-level documentation is currently local workspace documentation unless it is deliberately copied into one of the versioned repositories.

## 7. Known follow-up engineering work

1. Move the PostgreSQL connection string and all credentials into environment configuration; rotate any credential that has been exposed.
2. Compare the checked-in migration SQL with the live PostgreSQL schema. The current SQL file is a migration baseline, not proof of the complete live schema.
3. Reconcile the Firebase-era README and remaining compatibility/configuration files with the current runtime architecture.
4. Add automated API and Flutter tests for authentication, permissions, product/order flows, and database access.
5. Define production CORS, TLS, secrets management, database backups, migrations, and deployment configuration.
