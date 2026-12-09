# ZanNext — Initial Engineering Audit

**Audit date:** 2026-12-08
**Status:** Initial static/code/database review. This is not a penetration test or a complete manual QA pass. Findings must be revalidated as fixes are made.

## Executive assessment

The workspace is consolidated into one private Git repository, the FastAPI service is running, and the live PostgreSQL schema now has a tracked baseline plus three incremental migrations. The first remediation pass closed the highest-risk API authorization, order-integrity, review-eligibility, and cart gaps. The project is still not ready for public production deployment: payment-provider integration, account verification, secret rotation, deployment verification, full desktop QA, and broader integration coverage remain.

The desktop web experience has a persistent NavigationRail and responsive product grids, but remains a mobile-first Flutter application until the complete buyer/seller/admin journeys have been checked at wide desktop breakpoints.

## Current status of the original findings

The tables below preserve the initial audit evidence. The status summary here is authoritative for the current code state.

**Closed in source and covered by tests:** SEC-01, SEC-02, API-01, API-02, API-03, API-04, API-05, API-06, API-07, API-08, API-09, API-10, APP-03, WEB-01, WEB-03, DATA-01, REL-02, and CODE-01.

**Partially remediated; deployment or wider validation remains:** SEC-03 (Firestore rules deny access in source; deployment not verified), SEC-04 (legacy Stripe secret removed from active unified source; rotate the old key), SEC-05 (image proxy is allowlisted in source; deployment not verified), APP-01/APP-02 (active call sites use repositories/adapters; unused compatibility stubs remain), APP-04 (card collection disabled, Stripe SDK/startup/script removed from active client, and COD is active; no payment gateway), APP-05 (one Firebase deployment root selected; deployment not verified), APP-06 (11 Flutter widget tests and 21 API tests, including cart and review PostgreSQL integration tests; coverage is not comprehensive), WEB-02 (53 additional product grids made responsive; full screen-by-screen desktop QA remains), AUTH-01 (password minimum raised to eight characters; email verification is still not implemented), and CODE-02 (targeted changed-file analysis has no errors/warnings; legacy generated-code info lints remain).

**Closed in the latest verification pass:** DATA-02 (database readiness endpoint `/ready`, returning 503 when the database is unavailable) and DATA-03 (indexed SHA-256 token selector followed by Argon2 verification; migration `20261208_003_token_lookup.sql`).

**Still open:** API-11 (split the 3,003-line monolithic API module safely), WEB-04 (brand title/description corrected; production canonical/social image/indexing configuration remains pending), REL-01 (final app-store identifiers), real payment processing and verified webhooks, email verification/account recovery, Google/Apple/guest sign-in, account email-change/deletion flows, production secret rotation and key restrictions, backup scheduling/retention, full Firebase deployment verification, structured monitoring, production API/domain configuration, and complete desktop buyer/seller/admin QA.

**Credential exposure requiring action:** the previously tracked API runbook contained plaintext account credentials. The current runbook has been sanitized and no credentials remain in the current file. The old content remains in Git history (and may exist in the archived backend repository); rotate the affected account passwords. A Git-history rewrite would be required to remove the old blob from repository history and should be done only with a verified bundle backup and explicit approval because it rewrites commit IDs.

**Live data requiring product decisions:** four accounts have no password hash; all eleven users have `is_verified = false`; four legacy reviews have no matching delivered order; eight soft-deleted products have incomplete listing fields; and 94 expired, unrevoked token rows were present at the initial snapshot. No user, product, order, or review rows were deleted during this pass. The expired-token cleanup runs when a new refresh token is issued; the old rows have not been bulk-deleted.

## Release blockers — fix before public launch

| ID | Severity | Area | Finding | Evidence / impact |
|---|---|---|---|---|
| SEC-01 | Critical | API authorization | Several personal-data read routes do not require a JWT and trust a caller-supplied user ID or record ID. | `services/api/main.py`: `GET /users`, `/users/{user_id}`, `/orders`, `/orders/{order_id}`, `/chats`, `/chats/{chat_id}`, chat messages, notifications, wishlist, addresses, support threads/messages, and `/search/history` are unauthenticated. This exposes profile data, addresses, order details, notifications, private chats and search history. Add authentication and enforce ownership using the authenticated user, not a query parameter. |
| SEC-02 | Critical | API authentication | `/auth/dev-set-password` is registered twice and has no authentication. | `services/api/main.py` around lines 1857 and 1890. It allows an unauthenticated caller to set a password for any account if the route is reachable. Remove it from production code or gate it behind a strict local-development-only setting and authentication. |
| SEC-03 | Critical, conditional on deployment | Firebase / Firestore | Firestore rules grant broad read/write access to user, inventory, notification, review, cart, order, address, payment, wishlist, chat, search-history and seller collections. | `apps/mobile/firebase/firestore.rules`. Several `allow write: if true` rules also permit deletion. Verify the deployed Firebase rules immediately. Replace with per-user ownership and role-based rules before any Firebase deployment. |
| SEC-04 | Critical | Secrets | A Stripe test secret was hardcoded in the legacy Firebase Functions source. | `apps/mobile/firebase/functions/index.js`. The key has been removed from the unified repository source, and the initial commit was rewritten; a scan found no Stripe-secret pattern in the new repository's reachable history. The preserved local Git histories of both old repositories also had no matching tracked Stripe secret. **Revoke and replace the old Stripe key anyway** because it was briefly pushed in the first unified commit and may have been copied or cached. Do not paste secrets into chat or source control. |
| SEC-05 | Critical, conditional on deployment | Firebase Functions | The legacy `corsProxy` function accepts a caller-supplied URL and fetches it without a host allowlist or authentication. | `apps/mobile/firebase/functions/index.js`. If deployed, it can act as an open proxy / SSRF path into internal or third-party services. Remove it or implement strict destination allowlisting, URL validation, authentication and response limits. |

## High-priority correctness and business-logic risks

| ID | Severity | Area | Finding | Evidence / impact |
|---|---|---|---|---|
| API-01 | High | Orders | Order creation trusts client-supplied price, product name, images and seller ID. It checks that seller/product rows exist but does not confirm that the product belongs to that seller, is active, has stock, or still costs the submitted price. | `services/api/main.py`, `/orders` around line 1130. Derive all authoritative values from the database in one transaction and validate stock and seller/product relationship. |
| API-02 | High | Orders | General order update lets either participant modify `price`, `status`, `status_history` and address. | `OrderUpdate` and `PATCH /orders/{order_id}` around line 2626. Separate buyer-editable fields, seller workflow actions and admin-only fields. Enforce a valid state-transition matrix. |
| API-03 | High | Orders | The dedicated status endpoint allows either buyer or seller to set any allowed status, without role-specific transitions. | `PATCH /orders/{order_id}/status` around line 1175. A buyer should not be able to mark an order shipped; a seller should not be able to mark it delivered on the buyer's behalf. |
| API-04 | High | Products | Sellers can update moderation and ranking fields including `status`, `boosted`, `new_in` and `top_selling`. | `ProductUpdate` and `PATCH /products/{product_id}` around line 1018. Split public seller-editable fields from admin/moderation fields. |
| API-05 | High | Notifications | Any authenticated user can create a notification for an arbitrary `user_id`. The `/internal/notify` route also permits arbitrary target users without checking sender privileges. | `POST /notifications` around line 2506 and `/internal/notify` around line 2697. Restrict notification creation to trusted server workflows or admins. |
| API-06 | High | User accounts | Suspended/disabled status is not enforced by the current-user dependency. | `services/api/deps.py` selects `is_admin` but does not reject suspended users; the live `users` table has `is_suspended`. Enforce account status on login and every authenticated request. Email changes also need verification before becoming authoritative. |
| API-07 | High | Products | Public product detail uses `SELECT *`, and the public listing does not restrict results to approved/active products by default. | `GET /products/{product_id}` around line 166 and `GET /products` around line 107. Use explicit public response fields and a server-side visibility policy. |
| API-08 | High | Rate limiting | SlowAPI is configured with a default limit, but no `SlowAPIMiddleware` or route decorators are present. | `services/api/main.py` around line 1818. The intended rate limit is not applied by the current code. Add middleware and specific stricter limits for login, signup, reset and search. |
| API-09 | High | Password reset | The backend creates reset URLs on `http://localhost:8080` and only includes `oobCode`; the Flutter web bootstrap requires both `mode=resetPassword` and `oobCode`. | `services/api/main.py` around line 819 and `apps/mobile/lib/main.dart` in `_detectResetCode()`. The emailed link will not reliably enter the reset route and is not production-deployable. Use a configured HTTPS web origin and a single agreed URL contract. |
| API-10 | High | Reviews | Review creation does not require a completed purchase, and the live schema has no unique reviewer/product constraint. | `POST /products/{product_id}/reviews` around line 1641. Fake/duplicate reviews can distort ratings. Decide whether verified-purchase reviews are required and enforce uniqueness/business rules. |
| API-11 | High | API structure | `main.py` is a monolithic file of roughly 2,800 lines, and the dev password endpoint is duplicated. | Split routes, schemas, services and authorization policies into modules after the security fixes, not through a risky blind rewrite. |
| APP-01 | High | API migration | The auth compatibility layer returns `_UidRef`, which does not implement Firestore-style `.get()` or `.update()`, while two screens still call those methods. | `apps/mobile/lib/add_product/add_product_widget.dart` around line 157 and `apps/mobile/lib/home/home_widget.dart` around line 76. The add-product lookup silently fails; the home-page online-status update can throw at runtime. Replace both with repository/API calls. |
| APP-02 | High | Legacy data layer | The Firestore compatibility backend contains empty/no-op query implementations. Nine Dart files still call `queryInventoryRecord`; one calls `queryNotificationsRecord` and one calls `queryPayentRecord`. | `apps/mobile/lib/backend/backend.dart`. These legacy paths return empty streams/lists rather than real data. Confirm each call site is migrated to repositories or remove the dead screens. |
| APP-03 | High | Cart | There is no working cart API, PostgreSQL cart table, or populated cart screen in the current API-backed implementation. The old `CartRecord` and delete prompt still rely on Firestore-style references and stubs. | `apps/mobile/lib/backend/schema/cart_record.dart`, `apps/mobile/lib/components/deletepromt_widget.dart`; no `/cart` API routes or live `cart` table. Implement a real user-owned cart or formally scope the product to Buy Now only. |
| APP-04 | High | Checkout / payments | Checkout is cash-on-delivery only. No payment route/table/webhook exists in FastAPI. | The old Stripe Flutter SDK and card sheet are removed from the active app and retained under `docs/legacy/flutter/`; old Firebase Functions are archived. A real provider requires server-authoritative payment intents, signed webhook verification, idempotency, and an order/payment ledger. |
| APP-05 | High | Firebase migration | Two Firebase Functions directories and multiple Firebase deployment configs exist. The root config points at `apps/mobile/functions`, while the nested config points at `apps/mobile/firebase/functions`; these export different functions. The root config also references a Firestore rules path that is not present at that location. | `apps/mobile/firebase.json`, `apps/mobile/firebase/firebase.json`, `apps/mobile/functions/`, `apps/mobile/firebase/functions/`. Select one deployment root and one source of truth before deployment. |
| APP-06 | High | Tests | The only Flutter widget test is a default smoke test and currently fails because `FFLocalizations._prefs` is read before initialization. No backend test files were found. | `apps/mobile/test/widget_test.dart`; error at `lib/flutter_flow/internationalization.dart`. Build a proper test bootstrap, API unit/integration tests and authorization regression tests. |
| WEB-01 | High | Desktop web navigation | The app hides its bottom navigation on desktop, but `NavBarPage` does not provide a desktop navigation replacement. | `apps/mobile/lib/main.dart`, `_BottomNavBar` visibility. Desktop needs a persistent top navigation or sidebar, not just the mobile navigation removed. |
| WEB-02 | High | Responsive UI | The project has 354 Dart files and thousands of fixed-width declarations; the shared responsive helper exists but is not consistently used. | `apps/mobile/lib/utils/responsive.dart` and page widgets. The Home page has some responsive logic, but every primary journey needs breakpoint testing at phone, tablet and wide desktop sizes. |
| WEB-03 | High | API environment | The Flutter API client is hardcoded to `http://localhost:8000`. | `apps/mobile/lib/services/api_client.dart`. This only works in a narrow local-development setup; production web visitors resolve localhost to their own computer. Add build-time dev/staging/production HTTPS configuration. |

## Medium-priority maintainability and release readiness

| ID | Severity | Area | Finding | Evidence / impact |
|---|---|---|---|---|
| DATA-01 | Medium | Database migrations | The historical SQL baseline defines 14 tables, while the pre-hardening live PostgreSQL snapshot had 16. `auth_tokens` and `reports` were absent from the historical Flutter migration. | Initial audit evidence: `apps/mobile/migration/schema.sql` vs live `public` schema. The initial snapshot had 24 foreign keys and 43 indexes. A current API baseline and three incremental migrations are now tracked; continue schema-drift validation. |
| DATA-02 | Medium | Database health | `/health` returns `ok` without checking database readiness. | `services/api/main.py` around line 48. Separate liveness from readiness and include a bounded database check in readiness. |
| DATA-03 | Medium | Refresh-token lookup | Refresh-token rotation scans all active token hashes and runs Argon2 verification for each candidate. | `services/api/main.py` in `_revoke_refresh_token` and `/auth/refresh`. This cost grows with the number of active sessions. Use a token identifier/selector to find one hash efficiently. |
| AUTH-01 | Medium | Password policy | Signup/reset password minimum is six characters; email verification is not implemented as a required account state. | `services/api/main.py` signup/reset schemas and `deps.py`. Define a stronger password policy, verification lifecycle and account recovery controls. |
| WEB-04 | Medium | SEO / metadata | The web page declares `noindex`, and title/description/social metadata still says “Built with FlutterFlow” and uses a FlutterFlow preview image. The PWA description says “A new Flutter project.” | `apps/mobile/web/index.html`, `web/manifest.json`. Replace with ZanNext product messaging and intended SEO/indexing settings before public launch. |
| REL-01 | Medium | App identifiers | Android and iOS use `com.ZanNext.Company` as the application/bundle identifier. | `android/app/build.gradle` and `ios/Runner.xcodeproj/project.pbxproj`. Confirm the intended permanent reverse-domain identifier before store release; changing it later is disruptive. |
| REL-02 | Medium | Backend automation | No backend CI workflow or backend test suite is present. Only Flutter build/deploy workflows were found. | `apps/mobile/.github/workflows/`; no root/backend workflow. Add Python lint, tests, migration checks and build verification. |
| CODE-01 | Medium | Review notification | Review creation contains a copied support-notification block that references variables not defined in that handler; the exception is swallowed. | `services/api/main.py` immediately after the review insert. Fixed 2026-12-08: removed the copied support handler, require a delivered purchase, block self/duplicate reviews, and send a best-effort seller notification. |
| AUTH-02 | Medium | Authentication lifecycle | Google/Apple/guest sign-in methods are stubs; email-change is a no-op and account deletion currently only signs the user out. | `apps/mobile/lib/auth/api_auth/api_auth_manager.dart`. Social sign-in buttons are now disabled in the UI; implement provider token verification and account lifecycle endpoints before advertising these features. |
| CODE-02 | Medium | Flutter lint | The initial full analysis reported 699 info-level lint issues; the latest pass reports 689, mostly generated naming conventions, `print` statements and layout-style notices. No analyzer errors or warnings were found. | `apps/mobile/lib/**`. CI now treats info-level legacy findings as non-fatal while keeping warnings/errors fatal. Continue reducing findings in hand-written code and avoid blind edits to generated widgets. |

## Configuration and deployment observations

- The local API is currently healthy: `/health` returned HTTP 200, `/ready` confirmed PostgreSQL readiness, and OpenAPI now exposes 65 paths / 87 operations after the duplicate development-password routes were removed.
- The Flutter app has eleven passing widget tests covering bootstrap, desktop/mobile navigation, disabled card-entry screens, English/Swahili navigation and translation completeness, tablet navigation layout, and phone/tablet/desktop product-grid breakpoints. Full Dart analysis completed with 689 info-level findings and no errors or warnings; plain `flutter analyze` exits non-zero because info findings are fatal by default. CI now runs `flutter analyze --no-pub --no-fatal-infos`, keeping warnings/errors fatal while preserving the legacy generated-code baseline. A release web build completed successfully with the JavaScript compiler path (`flutter build web --release --no-wasm-dry-run`). The local build used the local API default; the CI build now uses a reserved `.invalid` API origin and is not deployable.
- Python `compileall` passed.
- PostgreSQL 17.6 is reachable. The live database contains 18 public tables, 26 foreign keys and 51 indexes after the tracked schema-hardening, cart, and token-selector migrations.
- The API dependency file pins Python package versions; `requirements-dev.txt` adds the HTTP test client. The suite now has 19 API authorization/model regression tests plus PostgreSQL-backed cart and verified-purchase review integration tests. All 21 pass with `ZANNEXT_RUN_DB_INTEGRATION=1` against a freshly bootstrapped disposable database; the database is dropped after the test and the live database is untouched.
- The Google Maps browser key was removed from `apps/mobile/web/index.html` because no active Google Maps widget or package usage was found. It remains in earlier Git history; verify its HTTP-referrer/API restrictions and rotate it in Google Cloud if it was not already restricted. The old Stripe publishable test key was redacted from the archived payment-manager source; publishable keys are not secret credentials, but the old Stripe integration is not active.
- The database password was moved out of `db.py` into the ignored local `.env`. Rotate it before production because it was previously hardcoded in local source. A scan of the preserved Git histories did not find a matching tracked database credential.
- Firebase client configuration files are present in the Flutter repo. These are client identifiers, not server secrets by themselves. Active Firestore rules now deny client access; Firebase rules/function deployment remains pending.

## Recommended remediation order

1. **Security baseline:** first-wave API authentication, ownership, notification, suspended-account, rate-limit, product moderation, and order-authorization fixes are in place. Rotate the old database credential and review historical Git objects before public release.
2. **Close legacy Firebase exposure:** active rules and the allowlisted image proxy are corrected in source, and deployment configuration is consolidated. Deploy only after verifying the Firebase project and allowed origins; rotate any historical Stripe secret.
3. **Commerce:** order creation, stock reservation, cancellation restoration, and role-specific status transitions are server-authoritative. The PostgreSQL-backed cart and multi-item cash-on-delivery checkout are implemented; a real payment provider remains open.
4. **Finish API migration:** active user, inventory, notification, and cart paths use API repositories. Unused compatibility stubs and every remaining screen still need a complete call-site/runtime audit.
5. **Authentication lifecycle:** reset-link contract is fixed. Email verification, refresh-token lifecycle hardening, and account-recovery monitoring remain.
6. **Tests and migrations:** app test bootstrap, eleven widget tests, 21 API tests including database-backed cart and review tests, and CI workflows are in place. Add broader integration/e2e coverage and backup scheduling and retention.
7. **Desktop web:** a NavigationRail and centered content frame are in place. Audit all major screens at phone/tablet/desktop breakpoints, configure production HTTPS API origins, and replace placeholder SEO metadata.
8. **Refactor safely:** split the large FastAPI module and remove duplicated/obsolete Firebase and FlutterFlow code only after the corresponding feature is verified on the API-backed path.

## Important safety rule

Do not run destructive database migrations, delete Firebase projects, remove Firebase configuration, or bulk-delete legacy FlutterFlow code until a verified backup exists and the active runtime dependencies are known. The old GitHub repositories (`zan-next-app` and `zannext-backend`) are archived as read-only historical backups; the unified private `zannext` repository is the only active source of truth.


## Remediation log — 2026-12-08

The following first-wave fixes have been applied locally and are being prepared for the unified repository:

- **SEC-01:** Added JWT requirements to private user/order/chat/notification/wishlist/address/support/search-history reads. User-scoped list routes now reject a different `user_id`; order/chat/message/support detail routes verify participant ownership. `/users/{id}` returns only a limited public profile to other signed-in users and keeps email/phone/admin fields private.
- **SEC-02:** Removed both duplicate unauthenticated `/auth/dev-set-password` registrations. OpenAPI no longer advertises the route.
- **API-05:** Direct notification creation is now admin-only. The internal notification route requires an order ID and verifies that both caller and target are order participants.
- **API-06:** Suspended accounts are now rejected at login and by the current-user dependency.
- **API-07:** Public product list/search/detail now expose active products only; product detail uses an explicit field list rather than `SELECT *`.
- **API-10:** Review creation now requires a delivered order, prevents seller self-reviews and duplicate reviews, validates message length, and sends a best-effort notification to the seller.
- **API-08:** Activated SlowAPI globally (300 requests/minute) and added per-IP limits to signup/login/reset routes (5/minute) and reset-token verification (10/minute). New and reset passwords now require at least eight characters.
- **API-01 / API-02:** Order creation now derives seller, name, price and images from a locked PostgreSQL product row, checks active status and stock, and reserves one unit. Status changes use buyer/seller/admin-specific transitions; cancellation restores the reserved unit. General order updates no longer accept client-controlled price, status or status history.
- **Notifications:** Replaced the accidental `/notifications/read-all` report-deletion handler with a user-scoped mark-all-read operation. The Buy Now client now sends only the product ID and buyer delivery details; it no longer supplies authoritative order price or seller data.
- Added backend authorization regression tests using `unittest`; all 21 pass when disposable PostgreSQL integration tests are enabled (19 API unit/regression tests plus database-backed cart and review tests).


- **SEC-03:** The active Firestore rules file now denies all client reads/writes. The old permissive rules and duplicate Firebase deployment config have been moved to `docs/legacy/` and are not referenced by the active config. This is a source change; it still needs a deliberate Firebase rules deployment.
- **SEC-05:** Replaced the unrestricted proxy with one active `corsProxy` function that permits only known image CDN hosts, validates and pins public DNS addresses, rejects redirects/non-image responses, limits payloads to 5 MiB, and applies request timeouts and bounded instances. The function source passes `node --check`; Firebase deployment is not yet performed.
- **API-09 / WEB-03:** Password reset URLs now use `PUBLIC_WEB_URL` and the `mode=resetPassword&oobCode=...` contract expected by Flutter. Flutter API URLs use `ZANNEXT_API_BASE_URL`; browser CORS origins are configurable with `CORS_ALLOWED_ORIGINS`.
- **APP-01 / APP-02:** Removed the two active Firestore-style user reference calls. Seller form defaults and home presence now use the API. Remaining inventory query call sites use a ProductRepository adapter; the home notification badge uses NotificationRepository.
- **APP-04:** Replaced card-number/expiry/CVV collection screens with an informational payment-method screen. Cash on delivery is the only active checkout method until a server-authoritative payment provider is integrated. The old Stripe Functions are retained under `docs/legacy/firebase-functions/` and are not deployed by the active Firebase config.
- **APP-05 / SEC-03:** Consolidated Firebase deployment to the single `apps/mobile/firebase.json` and `apps/mobile/functions/` codebase. The nested Firebase config and nested function package are archived under `docs/legacy/`.
- **WEB-01:** Added a persistent NavigationRail for tablet-landscape and desktop widths, kept the bottom navigation for smaller screens, and capped the main content frame at 1440 px. A responsive screen-by-screen audit remains necessary.
- Added an API CI workflow and a Flutter Web CI workflow. The API suite now contains 21 passing tests when `ZANNEXT_RUN_DB_INTEGRATION=1`; Flutter tests now cover app bootstrap, desktop/mobile navigation, disabled card-entry screens, and responsive product-grid breakpoints (eleven widget tests total, including English/Swahili navigation and translation completeness checks).

These changes are code-level remediations, not proof of production safety. The local systemd API service has been restarted and health-checked with the fixes active. Firebase rules/function deployment, Stripe key rotation, database credential rotation, email verification, real payment integration, broad end-to-end coverage, SEO metadata, and the full desktop web UX remain open items.


## Database integrity pass — 2026-12-08

- Created a private custom-format PostgreSQL backup outside the Git workspace before schema changes.
- Inspected all 18 live tables, columns, foreign keys, indexes, and row counts. No orphan records were found in the checked core relationships.
- Applied `20261208_001_integrity_and_query_indexes.sql` transactionally after duplicate and check-constraint preflight checks. The migration adds case-insensitive email uniqueness, one review per buyer/product, product/order/review checks, and query indexes. The applied version is recorded in `schema_migrations`.
- Signup, login, and password-reset account lookup now normalize email addresses to lowercase. Refresh-token issuance prunes expired tokens; existing expired rows were not bulk-deleted.
- Remaining data issues: four passwordless accounts, all 11 users unverified, four legacy reviews without delivered-order evidence, and eight soft-deleted product rows with incomplete listing fields. No user or commerce rows were deleted.


## Cart implementation — 2026-12-08

- Added `cart_items` with per-user/product uniqueness, cascading ownership/product references, and a bounded quantity check.
- Added authenticated cart list/add/update/remove/clear endpoints. Cart operations serialize per user and validate active products, ownership, and available stock.
- Added atomic multi-line cash-on-delivery checkout. Each cart line becomes an order using server-side price/seller/product data; stock is reserved in the same transaction and the cart is cleared only when all orders are created.
- Order cancellation now restores `total_items`, so multi-unit cart orders return the correct stock quantity.
- Added the Flutter cart model/repository/screen, product-detail add-to-cart action, and Cart entry in mobile bottom navigation and desktop NavigationRail. Desktop/tablet widths use the rail exclusively; the bottom bar is hidden at 768 px and above.
- API regression suite: 19 authorization/model tests and one database-backed multi-line cart checkout test pass. The integration test verifies add/update, stock ceiling, atomic checkout, cart clearing, order total/quantity, and cancellation stock restoration; it removes all temporary test rows.

- API CI now provisions PostgreSQL 17, bootstraps the captured baseline and migrations, and runs the database-backed cart integration test alongside the authorization suite.


## Verification update — 2026-12-08 (latest pass)

- **Database readiness:** added `GET /ready`, which borrows a pooled connection with a two-second timeout and returns HTTP 503 if PostgreSQL cannot answer `SELECT 1`. `/health` remains a lightweight liveness endpoint.
- **Token lookup:** added `token_lookup` and supporting indexes through `20261208_003_token_lookup.sql`. Refresh/reset flows select one token row by SHA-256 selector and still verify the Argon2 hash before accepting it. The live schema confirms the migration is applied. The current live database had no active unrevoked tokens at the inspection point; 94 expired unrevoked rows and 24 revoked rows were present. Legacy rows are not bulk-deleted.
- **Backend tests:** 21 tests pass against a freshly bootstrapped disposable PostgreSQL database, including the multi-item cart checkout/rollback/cancellation flow. The temporary database was dropped afterward. The normal no-database run has 19 passing tests and two expected integration-test skips.
- **Flutter tests:** all 11 widget tests pass, including English/Swahili translation coverage, navigation at phone/tablet/desktop widths, and 2/3/4-column product grids.
- **Flutter Web:** `flutter build web --release --no-wasm-dry-run` completed successfully using the JavaScript compiler. This proves compilation, not deployment or browser-based end-to-end correctness.
- **Backup restore:** the pre-migration custom-format dump was restored with PostgreSQL client 18.6 into a separate temporary database; all three migrations applied successfully and produced the expected 18-table schema. The temporary database was dropped; the live database was untouched.
- **Authentication UI:** signup now disables submission until the password is at least eight characters. Google and Apple sign-in controls are disabled until provider-backed authentication is implemented. The API still does not enforce email verification; account deletion and email-change endpoints are not implemented.
- **Dart analysis:** 689 info-level findings remain, mostly generated-code naming/style notices and `print` statements. There are no analyzer warnings or errors. The CI workflow now runs with `--no-fatal-infos` so actual warnings/errors remain build blockers.
- **CI safety:** the Flutter CI build uses `https://api.invalid` as a reserved, non-routable API origin because no production API domain has been selected. CI does not deploy this build.
- **Production blockers remain:** no live payment provider/webhook, email verification, production API domain/CORS setup, secret rotation, Firebase deployment verification, production SEO/canonical/social-image setup, or complete desktop journey QA has been completed. The pre-migration backup restore drill has passed.


## Legacy payment and web-entry cleanup — 2026-12-08

- Confirmed no active Flutter screen calls the old Stripe payment manager. Removed the Stripe initialization call from app startup, removed the Stripe JavaScript and unused Google Maps JavaScript (including its browser key) from `web/index.html`, and moved the old payment manager and no-op Cloud Functions shim into `docs/legacy/flutter/`.
- Removed `flutter_stripe`, `flutter_stripe_web`, and four orphaned Stripe platform packages from Flutter dependencies. The archived publishable test key was redacted. The app now has no active card-entry/payment-sheet path; cash on delivery remains the only checkout method.
- Replaced FlutterFlow placeholder title/description/social copy in web metadata and PWA manifest with ZanNext marketplace messaging. `noindex, nofollow` remains intentional until a production domain and canonical/social-image configuration are selected.
- Remaining external action: restrict/rotate the previously embedded Google Maps browser key in Google Cloud if its historical configuration is not already constrained. Its previous value remains in Git history; no history rewrite was performed.


## Verification update — 2026-12-09 (ZanNext web and bilingual navigation pass)

- **Flutter tests:** 11/11 tests pass. Added a translation completeness check requiring non-empty English and Swahili values for every localization entry, desktop and mobile Swahili navigation tests, and a tablet-width Swahili navigation overflow check.
- **Navigation localization:** desktop NavigationRail and mobile bottom navigation now use bilingual translation keys for Home, Saved, Cart, Post ad, Messages, and Profile. The mobile Saved label uses the shorter “Save / Hifadhi” wording to fit its tab width.
- **Desktop sign-in layout:** constrained the form content to a centered 560 px maximum width while retaining the existing ZanNext green/white visual system. Rendered review at 1440 px desktop and 390 px mobile widths; the mobile layout remains unchanged and the desktop form is no longer stretched across the viewport.
- **Flutter analysis:** `flutter analyze --no-pub --no-fatal-infos` passes with 689 informational findings and no analyzer errors or warnings.
- **Flutter Web:** the updated release build completed successfully with the JavaScript compiler and the reserved `https://release-check.invalid` API origin. This is a compile verification, not a production deployment.
- **Backend baseline:** 19 API authorization/model tests pass; two PostgreSQL integration tests are skipped in the normal run because they require an explicitly enabled disposable database. No live database integration tests were run in this pass.
- **Repository safety:** `git diff --check` passed before the final UI adjustment; a final whitespace/status check remains to be run. No existing user changes were discarded, and no commit or push has been performed.
- **Visual QA scope:** sign-in has been rendered at desktop and mobile sizes, and navigation has widget coverage at phone, tablet, and desktop widths. Authenticated buyer, seller, and admin journeys still require full screen-by-screen visual and end-to-end QA.


## Delivery-first marketplace decision — 2026-12-09

- Product direction confirmed with the owner: ZanNext must not collect, hold, transfer, or escrow buyer/seller funds. Do not add card checkout, wallets, or online payment processing as part of the initial delivery model.
- Intended journey: buyer discovers product → contacts seller and agrees product/price → buyer submits delivery request → seller confirms availability and delivery terms → a separately registered delivery person is assigned → courier collects and hands over the item → buyer/seller settle payment directly using a mutually agreed local method. The app records operational status and handover evidence, not financial settlement.
- Current backend already supports buyer/seller chat, delivery address and notes, pending/confirmed/shipped/delivered/cancelled order statuses, and order status history. Cart checkout creates one pending order per cart line, reserves stock immediately, and releases stock on cancellation. No driver account, driver identity/assignment, driver-specific authorization, or proof-of-handover flow was found. Existing driver name/number fields are not a secure courier workflow.
- Current product detail copy incorrectly promises “Free delivery in Zanzibar”; changed to “Delivery arranged with the seller” (English and Swahili). Cart request wording no longer promises cash-on-delivery as the only payment method. It explicitly states ZanNext does not collect online payments and that payment is arranged directly between buyer and seller. Delivery fee and delivery-person arrangements must be agreed before dispatch.
- **Safety boundary:** do not describe ZanNext as guaranteeing product quality, delivery, payment, refunds, or courier conduct until corresponding operational controls and support procedures exist. Keep buyer/seller contact, delivery assignment, status history, cancellation rules, and dispute/reporting records explicit. Country-specific payment, consumer-protection, courier, and privacy obligations must be checked before launch in the chosen jurisdiction.

## Zanzibar-first rollout update — 2026-12-09

- Launch geography is Zanzibar only: Unguja and Pemba, represented by the five regions and eleven districts. The launch location picker accepts a free-text shehia, village or neighbourhood so the locality list does not exclude smaller settlements.
- Mainland Tanzania is not selectable in the launch flow. The 26 mainland regions are recorded as a phase-two scope; their district/locality dataset must be completed and verified before enabling mainland rollout.
- Saved address and user profile records now include a `region` field. Migration `20261209_004_zanzibar_location_region.sql` adds it to PostgreSQL.
- Payment remains outside ZanNext: the buyer and seller arrange payment directly. ZanNext does not collect or hold funds.
- API regression suite: 21 passed; 2 database integration tests skipped because PostgreSQL was unavailable during this check.
- Flutter widget suite: 12 passed after the Zanzibar region/district coverage test was added.
- Flutter static analysis: no errors or warnings; 689 informational lints remain in generated/legacy UI code.
- Firebase SDK packages are absent from Flutter dependencies. Firebase Android Gradle plugins, iOS Firestore pod/configuration, Firebase web messaging service worker, Firebase project config, and the Firebase Functions image proxy were removed. The web image proxy now runs as a rate-limited, HTTPS-only, hostname-allowlisted FastAPI endpoint. Generated Firestore-compatible adapters and legacy category creation call sites still remain; they require migration to repository-backed FastAPI/PostgreSQL operations before claiming the Flutter code cleanup is complete.
- A separate, permission-controlled delivery-partner workflow is still a release blocker. The current order state flow still allows seller-side shipping updates and buyer-side delivery confirmation without an assigned courier record.
- The location migration has not been applied to the local PostgreSQL database because the database service was unavailable. Apply and verify it before deploying the API.
