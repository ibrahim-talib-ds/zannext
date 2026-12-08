# ZanNext — Initial Engineering Audit

**Audit date:** 2026-12-08
**Status:** Initial static/code/database review. This is not a penetration test or a complete manual QA pass. Findings must be revalidated as fixes are made.

## Executive assessment

The workspace is consolidated into one private Git repository, the FastAPI service is running, and the live PostgreSQL schema now has a tracked baseline plus two incremental migrations. The first remediation pass closed the highest-risk API authorization, order-integrity, review-eligibility, and cart gaps. The project is still not ready for public production deployment: payment-provider integration, account verification, secret rotation, deployment verification, full desktop QA, and broader integration coverage remain.

The desktop web experience has a persistent NavigationRail and responsive product grids, but remains a mobile-first Flutter application until the complete buyer/seller/admin journeys have been checked at wide desktop breakpoints.

## Current status of the original findings

The tables below preserve the initial audit evidence. The status summary here is authoritative for the current code state.

**Closed in source and covered by tests:** SEC-01, SEC-02, API-01, API-02, API-03, API-04, API-05, API-06, API-07, API-08, API-09, API-10, APP-03, WEB-01, WEB-03, DATA-01, REL-02, and CODE-01.

**Partially remediated; deployment or wider validation remains:** SEC-03 (Firestore rules deny access in source; deployment not verified), SEC-04 (legacy Stripe secret removed from active unified source; rotate the old key), SEC-05 (image proxy is allowlisted in source; deployment not verified), APP-01/APP-02 (active call sites use repositories/adapters; unused compatibility stubs remain), APP-04 (card collection disabled and COD is active; no payment gateway), APP-05 (one Firebase deployment root selected; deployment not verified), APP-06 (7 Flutter widget tests and 16 API tests; coverage is not comprehensive), WEB-02 (53 additional product grids made responsive; full screen-by-screen desktop QA remains), AUTH-01 (password minimum raised to eight characters; email verification is still not implemented), and CODE-02 (targeted changed-file analysis has no errors/warnings; legacy generated-code info lints remain).

**Still open:** API-11 (split the monolithic API module), DATA-02 (database readiness health check), DATA-03 (indexed refresh-token lookup rather than scanning Argon2 hashes), WEB-04 (SEO/social/PWA metadata), REL-01 (final app-store identifiers), real payment processing and verified webhooks, email verification/account recovery, production secret rotation and key restrictions, a tested database restore, full Firebase deployment verification, structured monitoring, and complete desktop buyer/seller/admin QA.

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
| APP-04 | High | Checkout / payments | The current Buy Now flow creates an order and labels payment as cash on delivery. The Stripe payment function is not called from any Dart screen, there is no payment route/table/webhook in FastAPI, and the two Firebase Functions directories expose different functions. | `apps/mobile/lib/components/buy_now_sheet_widget.dart`, `payment_manager.dart`, `services/api/main.py`, and Firebase Functions directories. If Stripe is a required payment method, design a server-authoritative payment flow with webhook verification and an order/payment ledger. If cash-on-delivery is intentional, remove the unused Stripe path only after confirming it is not deployed. |
| APP-05 | High | Firebase migration | Two Firebase Functions directories and multiple Firebase deployment configs exist. The root config points at `apps/mobile/functions`, while the nested config points at `apps/mobile/firebase/functions`; these export different functions. The root config also references a Firestore rules path that is not present at that location. | `apps/mobile/firebase.json`, `apps/mobile/firebase/firebase.json`, `apps/mobile/functions/`, `apps/mobile/firebase/functions/`. Select one deployment root and one source of truth before deployment. |
| APP-06 | High | Tests | The only Flutter widget test is a default smoke test and currently fails because `FFLocalizations._prefs` is read before initialization. No backend test files were found. | `apps/mobile/test/widget_test.dart`; error at `lib/flutter_flow/internationalization.dart`. Build a proper test bootstrap, API unit/integration tests and authorization regression tests. |
| WEB-01 | High | Desktop web navigation | The app hides its bottom navigation on desktop, but `NavBarPage` does not provide a desktop navigation replacement. | `apps/mobile/lib/main.dart`, `_BottomNavBar` visibility. Desktop needs a persistent top navigation or sidebar, not just the mobile navigation removed. |
| WEB-02 | High | Responsive UI | The project has 354 Dart files and thousands of fixed-width declarations; the shared responsive helper exists but is not consistently used. | `apps/mobile/lib/utils/responsive.dart` and page widgets. The Home page has some responsive logic, but every primary journey needs breakpoint testing at phone, tablet and wide desktop sizes. |
| WEB-03 | High | API environment | The Flutter API client is hardcoded to `http://localhost:8000`. | `apps/mobile/lib/services/api_client.dart`. This only works in a narrow local-development setup; production web visitors resolve localhost to their own computer. Add build-time dev/staging/production HTTPS configuration. |

## Medium-priority maintainability and release readiness

| ID | Severity | Area | Finding | Evidence / impact |
|---|---|---|---|---|
| DATA-01 | Medium | Database migrations | The historical SQL baseline defines 14 tables, while the live PostgreSQL database has 16. `auth_tokens` and `reports` exist live but are absent from the baseline. | `apps/mobile/migration/schema.sql` vs live `public` schema. The live database has 24 foreign keys and 43 indexes, but schema history is incomplete. Introduce versioned migrations and reconcile every live column/constraint before future deployments. |
| DATA-02 | Medium | Database health | `/health` returns `ok` without checking database readiness. | `services/api/main.py` around line 48. Separate liveness from readiness and include a bounded database check in readiness. |
| DATA-03 | Medium | Refresh-token lookup | Refresh-token rotation scans all active token hashes and runs Argon2 verification for each candidate. | `services/api/main.py` in `_revoke_refresh_token` and `/auth/refresh`. This cost grows with the number of active sessions. Use a token identifier/selector to find one hash efficiently. |
| AUTH-01 | Medium | Password policy | Signup/reset password minimum is six characters; email verification is not implemented as a required account state. | `services/api/main.py` signup/reset schemas and `deps.py`. Define a stronger password policy, verification lifecycle and account recovery controls. |
| WEB-04 | Medium | SEO / metadata | The web page declares `noindex`, and title/description/social metadata still says “Built with FlutterFlow” and uses a FlutterFlow preview image. The PWA description says “A new Flutter project.” | `apps/mobile/web/index.html`, `web/manifest.json`. Replace with ZanNext product messaging and intended SEO/indexing settings before public launch. |
| REL-01 | Medium | App identifiers | Android and iOS use `com.ZanNext.Company` as the application/bundle identifier. | `android/app/build.gradle` and `ios/Runner.xcodeproj/project.pbxproj`. Confirm the intended permanent reverse-domain identifier before store release; changing it later is disruptive. |
| REL-02 | Medium | Backend automation | No backend CI workflow or backend test suite is present. Only Flutter build/deploy workflows were found. | `apps/mobile/.github/workflows/`; no root/backend workflow. Add Python lint, tests, migration checks and build verification. |
| CODE-01 | Medium | Review notification | Review creation contains a copied support-notification block that references variables not defined in that handler; the exception is swallowed. | `services/api/main.py` immediately after the review insert. Fixed 2026-12-08: removed the copied support handler, require a delivered purchase, block self/duplicate reviews, and send a best-effort seller notification. |
| CODE-02 | Medium | Flutter lint | `flutter analyze --no-pub` reported 699 info-level lint issues, including production `print`, generated naming conventions and layout-style notices. No analyzer error/warning diagnostics were present in the captured output, but the command exits non-zero because of the info-level findings. | `apps/mobile/lib/**`. Triage generated-code noise separately from hand-written code and set a realistic lint baseline. |

## Configuration and deployment observations

- The local API is currently healthy: `/health` returned HTTP 200 and OpenAPI exposed 60 paths after the duplicate development-password routes were removed.
- The Flutter app has seven passing widget tests covering bootstrap, desktop/mobile navigation, disabled card-entry screens, and phone/tablet/desktop product-grid breakpoints. The latest targeted Dart analysis of the modified shell/cart/product-detail files found 10 info-level lints and no errors or warnings. The full generated-code analysis was stopped after several minutes of sustained CPU use; its earlier baseline contained roughly 699 info-level findings. A release web build completed successfully using the JavaScript compiler path (`flutter build web --release --no-pub --no-wasm-dry-run`) with the local API URL supplied at build time.
- Python `compileall` passed.
- PostgreSQL 17.6 is reachable. The live database contains 18 public tables, 26 foreign keys and 51 indexes after the tracked schema-hardening and cart migrations.
- The API dependency file pins Python package versions; `requirements-dev.txt` adds the HTTP test client. The suite now has 15 API authorization/model regression tests plus one PostgreSQL-backed cart checkout integration test (16 pass with `ZANNEXT_RUN_DB_INTEGRATION=1`).
- The Google Maps browser key is embedded in `apps/mobile/web/index.html`. Browser keys are visible by design, but the key must be restricted by allowed HTTP referrers and enabled APIs in Google Cloud. The Stripe publishable key is also client-side; that is expected. Never place Stripe secret keys in Flutter code.
- The database password was moved out of `db.py` into the ignored local `.env`. Rotate it before production because it was previously hardcoded in local source. A scan of the preserved Git histories did not find a matching tracked database credential.
- Firebase client configuration files are present in the Flutter repo. These are client identifiers, not server secrets by themselves. Active Firestore rules now deny client access; Firebase rules/function deployment remains pending.

## Recommended remediation order

1. **Security baseline:** first-wave API authentication, ownership, notification, suspended-account, rate-limit, product moderation, and order-authorization fixes are in place. Rotate the old database credential and review historical Git objects before public release.
2. **Close legacy Firebase exposure:** active rules and the allowlisted image proxy are corrected in source, and deployment configuration is consolidated. Deploy only after verifying the Firebase project and allowed origins; rotate any historical Stripe secret.
3. **Commerce:** order creation, stock reservation, cancellation restoration, and role-specific status transitions are server-authoritative. The PostgreSQL-backed cart and multi-item cash-on-delivery checkout are implemented; a real payment provider remains open.
4. **Finish API migration:** active user, inventory, notification, and cart paths use API repositories. Unused compatibility stubs and every remaining screen still need a complete call-site/runtime audit.
5. **Authentication lifecycle:** reset-link contract is fixed. Email verification, refresh-token lifecycle hardening, and account-recovery monitoring remain.
6. **Tests and migrations:** app test bootstrap, seven widget tests, 16 API tests including a database-backed cart test, and CI workflows are in place. Add broader integration/e2e coverage and a tested restore procedure.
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
- Added backend authorization regression tests using `unittest`; all 16 pass when the disposable PostgreSQL integration test is enabled (15 API unit/regression tests plus one database-backed cart test).


- **SEC-03:** The active Firestore rules file now denies all client reads/writes. The old permissive rules and duplicate Firebase deployment config have been moved to `docs/legacy/` and are not referenced by the active config. This is a source change; it still needs a deliberate Firebase rules deployment.
- **SEC-05:** Replaced the unrestricted proxy with one active `corsProxy` function that permits only known image CDN hosts, validates and pins public DNS addresses, rejects redirects/non-image responses, limits payloads to 5 MiB, and applies request timeouts and bounded instances. The function source passes `node --check`; Firebase deployment is not yet performed.
- **API-09 / WEB-03:** Password reset URLs now use `PUBLIC_WEB_URL` and the `mode=resetPassword&oobCode=...` contract expected by Flutter. Flutter API URLs use `ZANNEXT_API_BASE_URL`; browser CORS origins are configurable with `CORS_ALLOWED_ORIGINS`.
- **APP-01 / APP-02:** Removed the two active Firestore-style user reference calls. Seller form defaults and home presence now use the API. Remaining inventory query call sites use a ProductRepository adapter; the home notification badge uses NotificationRepository.
- **APP-04:** Replaced card-number/expiry/CVV collection screens with an informational payment-method screen. Cash on delivery is the only active checkout method until a server-authoritative payment provider is integrated. The old Stripe Functions are retained under `docs/legacy/firebase-functions/` and are not deployed by the active Firebase config.
- **APP-05 / SEC-03:** Consolidated Firebase deployment to the single `apps/mobile/firebase.json` and `apps/mobile/functions/` codebase. The nested Firebase config and nested function package are archived under `docs/legacy/`.
- **WEB-01:** Added a persistent NavigationRail for tablet-landscape and desktop widths, kept the bottom navigation for smaller screens, and capped the main content frame at 1440 px. A responsive screen-by-screen audit remains necessary.
- Added an API CI workflow and a Flutter Web CI workflow. The API suite now contains 16 passing tests when `ZANNEXT_RUN_DB_INTEGRATION=1`; Flutter tests now cover app bootstrap, desktop/mobile navigation, disabled card-entry screens, and responsive product-grid breakpoints (seven widget tests total).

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
- API regression suite: 15 authorization/model tests and one database-backed multi-line cart checkout test pass. The integration test verifies add/update, stock ceiling, atomic checkout, cart clearing, order total/quantity, and cancellation stock restoration; it removes all temporary test rows.

- API CI now provisions PostgreSQL 17, bootstraps the captured baseline and migrations, and runs the database-backed cart integration test alongside the authorization suite.
