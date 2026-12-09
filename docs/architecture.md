# ZanNext — System Architecture

## 1. System overview

ZanNext is one coordinated marketplace codebase. Flutter provides the mobile and responsive web client; FastAPI owns application APIs and authorization; PostgreSQL is the primary application database.

```mermaid
flowchart TD
    U[Buyer / Seller / Admin] --> APP[Flutter mobile + web\napps/mobile]
    APP -->|HTTPS / JSON + JWT| API[FastAPI REST API\nservices/api]
    API -->|psycopg connection pool| DB[(PostgreSQL\nzannext)]
    API --> AUTH[JWT token utilities]
    API --> MAIL[Resend email API\noptional]
    API --> PUSH[Cloudflare Worker]
    PUSH --> FCM[Firebase Cloud Messaging]
    APP --> SEC[Platform secure token storage]
    APP --> IMG[Allowlisted Firebase image proxy\nFlutter Web only]
```

The API is the source of truth for user, product, order, chat, review, wishlist, address, notification, and support data. The Flutter app does not connect directly to PostgreSQL or Firestore.

## 2. Repository layout

```text
zannext/
├── apps/mobile/       # Flutter Android, iOS and web client
├── services/api/      # FastAPI service and PostgreSQL access
├── docs/              # Architecture, database, development and audit notes
├── assets/brand/      # Shared brand assets
└── .github/workflows/ # API and Flutter Web CI
```

The repository root is the single Git boundary. Run Git commands from the root so frontend, backend, documentation, and CI changes are reviewed together. The previous independent frontend/backend histories are preserved outside the workspace and their original GitHub repositories remain historical references.

## 3. Component responsibilities

### Flutter client — `apps/mobile`

- Flutter / Dart app for buyer, seller, and administrator workflows.
- `lib/services/api_client.dart` centralizes HTTP requests, JSON parsing, bearer-token attachment, and refresh-on-401 behavior.
- `ZANNEXT_API_BASE_URL` selects the API origin at build/run time. The default localhost value is for workstation development only.
- `flutter_secure_storage` stores access and refresh tokens on supported platforms.
- `lib/repositories/` contains API-backed repositories for products, users, cart, orders, notifications, addresses, chats, and other features.
- `lib/backend/backend.dart` retains FlutterFlow compatibility types. Inventory query compatibility now delegates to `ProductRepository`; unused legacy Firestore-style query helpers remain stubs and must not be reintroduced as data sources.
- `NavBarPage` uses a NavigationRail at tablet-landscape/desktop widths and a bottom navigation bar on smaller screens. The main content frame is capped at 1440 px; individual screens still need responsive review.

### FastAPI service — `services/api`

- `main.py` defines API routes and request/response models.
- `config.py` loads JWT, email, database, public-web URL, and CORS settings from environment variables / `.env`.
- `security.py` contains password hashing and token utilities.
- `db.py` assembles the PostgreSQL connection string from environment-backed settings and creates a bounded psycopg connection pool (2–20 connections).
- `deps.py` contains shared authentication and optional-auth dependencies, including suspended-account checks.
- `tests/` contains API authorization and order-policy regression tests.

### PostgreSQL

PostgreSQL stores users, products, orders, chats, messages, reviews, addresses, wishlists, notifications, support conversations, and related data. See [database.md](database.md). The historical SQL migration is not a complete representation of the live schema.

### Firebase boundary

There is one active Firebase config at `apps/mobile/firebase.json`. The active Functions codebase contains only the allowlisted image proxy used by Flutter Web. Firestore client reads/writes are denied by the active rules because app data is served by FastAPI/PostgreSQL. Old Firestore rules and old Stripe Functions are archived under `docs/legacy/` and are not part of the active deployment.

## 4. Main request lifecycle

1. A user interacts with a Flutter screen.
2. The feature/repository calls `ApiClient`.
3. `ApiClient` sends an HTTP request to `ZANNEXT_API_BASE_URL`, attaching a bearer access token when required.
4. FastAPI validates the request and resolves the current user for protected operations.
5. The route enforces identity, ownership, role, and business-state rules.
6. SQL executes through the shared psycopg connection pool.
7. PostgreSQL returns rows; the API serializes the response as JSON.
8. The Flutter client maps the response into feature models and updates the UI.
9. If a protected request receives HTTP 401, the client attempts `/auth/refresh` once and retries the original request when refresh succeeds.

## 5. Authentication and security boundaries

- Password hashing and JWT creation/validation are implemented by the API.
- The mobile client stores access and refresh tokens using platform secure storage. Refresh tokens are high-entropy opaque values; the database stores both an indexed SHA-256 selector and an Argon2 verifier hash.
- Private API routes require authentication; user-scoped routes enforce ownership, and administrative operations enforce admin role server-side.
- Order creation derives price, seller, product name, and images from the locked product row. Client-submitted values are not authoritative.
- Secrets are supplied through environment configuration, not source files. The previous database password has been moved to the ignored local `.env`; rotate it because it was once embedded in source.
- `PUBLIC_WEB_URL` defines password-reset links. `CORS_ALLOWED_ORIGINS` defines production browser origins. Do not deploy with localhost defaults.
- The Firebase image proxy accepts only allowlisted HTTPS image hosts, validates/pins public DNS results, rejects redirects and non-image responses, and caps response size. It is source-configured but has not been deployed from this unified config.
- Checkout currently supports cash on delivery only. The unused Flutter Stripe SDK, startup initialization, browser Stripe script, and no-op Cloud Functions shim have been removed from the active app; historical payment code is archived under `docs/legacy/flutter/`.
- Active Firestore rules deny all client access. Do not restore the archived permissive rules.

## 6. Development and deployment boundaries

- Local API service: user-level systemd unit `local-zannext-backend`.
- Local API health endpoint: `http://127.0.0.1:8000/health`.
- Flutter web development: `flutter run -d chrome --dart-define=ZANNEXT_API_BASE_URL=http://localhost:8000`.
- Android emulator development: `--dart-define=ZANNEXT_API_BASE_URL=http://10.0.2.2:8000`.
- Production web build: `flutter build web --release --dart-define=ZANNEXT_API_BASE_URL=https://<your-api-domain>`.
- Configure API `PUBLIC_WEB_URL` and `CORS_ALLOWED_ORIGINS` for the actual production web domain.
- See [development.md](development.md) before changing local service, database, Firebase, or deployment configuration.

## 7. Known follow-up engineering work

1. Rotate the database credential previously embedded in source and audit all historical Git objects before any public release.
2. Reconcile the 14-table historical migration baseline with the live PostgreSQL schema and add reviewed migrations.
3. Audit the complete buyer/seller/admin journeys: product moderation, inventory, cart, checkout, order fulfillment, reviews, messaging, and support.
4. Implement a real cart and a server-authoritative payment provider before enabling card payments; current checkout is cash-on-delivery only.
5. Add broader API, integration, and end-to-end tests; the current suite is a security regression baseline, not full feature coverage.
6. Implement email verification, Google/Apple OAuth token verification, account email changes/deletion, and a recovery flow for legacy passwordless accounts.
7. Review every screen at mobile, tablet, and desktop breakpoints; add desktop-appropriate product grids, seller/admin dashboards, and navigation where needed.
8. Define production TLS, secrets management, backups, monitoring, rate-limit tuning, email deliverability, and release/rollback procedures.
