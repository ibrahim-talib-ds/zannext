# ZanNext — PostgreSQL Data Model

## 1. Database role

PostgreSQL is the primary persistent data store used by the FastAPI service. The Flutter application accesses application data through the API rather than connecting directly to PostgreSQL.

The historical `apps/mobile/migration/schema.sql` file documents a 14-table Firestore-to-PostgreSQL migration baseline. It is not the authoritative live schema. The running PostgreSQL 17.6 database was inspected on 2026-12-08 and currently contains 18 public tables, 26 foreign-key constraints, and 51 indexes after the tracked hardening, cart, and token-lookup migrations.

## 2. Entity relationship diagram

```mermaid
erDiagram
    USERS ||--o{ PRODUCTS : sells
    USERS ||--o{ ADDRESSES : owns
    USERS ||--o{ ORDERS : buys
    USERS ||--o{ ORDERS : fulfills
    PRODUCTS o|--o{ ORDERS : ordered_as
    USERS ||--o{ CHATS : buyer
    USERS ||--o{ CHATS : seller
    PRODUCTS o|--o{ CHATS : discussed_in
    CHATS ||--o{ CHAT_MESSAGES : contains
    USERS ||--o{ CHAT_MESSAGES : sends
    PRODUCTS ||--o{ REVIEWS : receives
    USERS ||--o{ REVIEWS : writes
    USERS ||--o{ WISHLIST : saves
    PRODUCTS ||--o{ WISHLIST : saved_item
    USERS ||--o{ NOTIFICATIONS : receives
    USERS ||--o{ SUPPORT_CHATS : opens
    SUPPORT_CHATS ||--o{ SUPPORT_MESSAGES : contains
    USERS o|--o{ SUPPORT_MESSAGES : sends
    USERS ||--o{ SEARCH_HISTORY : searches
    USERS ||--o{ PRODUCT_VIEWS : views
    PRODUCTS ||--o{ PRODUCT_VIEWS : viewed
    CATEGORY_CONFIG ||--o{ PRODUCTS : classifies
```

`CATEGORY_CONFIG` is represented as a logical classification relationship: the migration SQL stores category keys as text and does not declare a foreign-key constraint from products to category_config.

## 3. Core entities

| Table | Purpose | Main relationships |
|---|---|---|
| `users` | Buyer, seller, and administrator identity/profile | Parent of most user-owned records |
| `category_config` | Configurable category labels, images, and routes | Logical classification for products |
| `products` | Seller listings, pricing, stock, images, and status | Belongs to a seller; referenced by orders, chats, reviews, wishlists, and views |
| `addresses` | Saved delivery addresses | Belongs to a user |
| `orders` | Buyer/seller transaction and order status | References buyer, seller, and optional product |
| `chats` | Buyer/seller conversation context | References buyer, seller, and optional product |
| `chat_messages` | Messages within a chat | References chat and sender |
| `reviews` | Product ratings and feedback | References product, reviewer, and optional seller |
| `wishlist` | Saved products | Join entity between users and products |
| `notifications` | In-app notification records | Belongs to a user; product ID is not declared as an FK in the baseline SQL |
| `support_chats` | Customer support threads | Belongs to a user |
| `support_messages` | Messages in support threads | References support thread and optional user sender |
| `search_history` | User search terms | Belongs to a user |
| `product_views` | User/product view tracking | Join entity between users and products |

## 4. Relationship rules

- A user can publish many products; each product has one seller (`products.seller_id`).
- An order records a buyer and seller and may reference a product. Buyer and seller are both user records.
- A chat records buyer and seller participants and may be associated with a product. Each chat can contain many messages.
- A review belongs to a product and reviewer; it may also identify a seller.
- A wishlist row connects one user to one product. The baseline SQL enforces uniqueness for `(user_id, product_id)`.
- Addresses, notifications, support threads, and search history are user-owned records.
- Product views connect users and products; the baseline SQL enforces one view row per `(product_id, user_id)`.
- `ON DELETE CASCADE` is explicitly configured for selected dependent records such as addresses, chat messages, reviews, wishlist rows, notifications, support messages, search history, and product views. Other relationships do not automatically cascade in the baseline SQL.

## 5. Schema completeness warning

The FastAPI source also references tables such as `auth_tokens` and `reports`, which are not defined in the 14-table migration baseline shown in `apps/mobile/migration/schema.sql`. Treat the migration SQL as incomplete relative to the current API until the live database and all migration scripts are reconciled.

Do not run this SQL file against an existing database without:

1. Taking and verifying a current database backup.
2. Inspecting the live schema and migration history.
3. Checking existing table definitions, indexes, constraints, and data.
4. Preparing a reviewed, incremental migration plan.

## 6. Data ownership

The API service connects as the restricted `zannext_app` PostgreSQL role, which has no superuser, database-creation, or role-creation privileges. Schema bootstrap/migration commands use a separate administrator credential stored in the ignored `services/api/.env.migrations` file; that file is not loaded by the API runtime. The mobile application should request data through authenticated API endpoints. The database enforces referential integrity where constraints are declared; the API must additionally enforce user ownership and administrator permissions for operations.


## 7. Verified live schema — 2026-12-08

The current live database contains these 18 tables:

`addresses`, `auth_tokens`, `cart_items`, `category_config`, `chat_messages`, `chats`, `notifications`, `orders`, `product_views`, `products`, `reports`, `reviews`, `schema_migrations`, `search_history`, `support_chats`, `support_messages`, `users`, and `wishlist`.

The live schema has 26 declared foreign keys and 51 indexes. In addition to the relationships above, `auth_tokens.user_id` references users; `chat_messages.sender_id` references users; `orders.product_id` references products; and `reviews.seller_id` references users. `notifications.product_id`, `reports.target_id`, and `category_config` product classification remain logical references rather than enforced foreign keys. The exact column definitions are maintained in the live database; do not treat the old 14-table SQL file as a deployable schema snapshot.

### Current row-count snapshot

| Table | Rows |
|---|---:|
| users | 11 |
| cart_items | 0 |
| products | 16 |
| orders | 2 |
| reviews | 4 |
| chats / chat_messages | 5 / 11 |
| addresses | 3 |
| wishlist | 4 |
| notifications | 65 |
| auth_tokens | 118 before cleanup-on-next-token-issuance |
| reports | 0 |
| product_views | 16 |
| search_history | 22 |
| support_chats / support_messages | 2 / 9 |
| category_config | 17 |

### Data-quality findings

- No duplicate email groups (case-insensitive), duplicate `(product_id, reviewer_id)` groups, duplicate wishlist pairs, or orphan rows were found in the checked user/product/order/chat/address/wishlist/notification/support relationships.
- All eight active products have a positive price, non-negative stock, category, and image. Eight soft-deleted products have zero price and incomplete listing fields; public product routes must continue to exclude them.
- Four existing reviews have no matching delivered order. These are legacy records. The API now requires a delivered purchase for new reviews; do not silently delete or rewrite historical reviews without a product decision.
- Four of the eleven user rows have no password hash, and all eleven currently have `is_verified = false`. The API does not yet enforce email verification. Determine whether passwordless users are intended external-auth accounts before account-recovery work.
- The token table contained 94 expired, unrevoked rows and 24 revoked rows at the initial snapshot. Expired rows are pruned when a new refresh token is issued; no live token rows were bulk-deleted during this pass.
- The database backup created before the hardening migration is stored outside the Git workspace at `/home/ibrahim/Projects/ZanNext.archive/zannext-pre-migration-20261208.dump` with owner-only permissions. A full restore drill passed on 2026-12-08 using PostgreSQL client 18.6: the dump restored to a disposable database, all three migrations applied, the expected 18-table schema was verified, and the disposable database was dropped. The system default `pg_restore` 16.15 cannot read this PostgreSQL 18.6 custom-format archive; use `/usr/lib/postgresql/18/bin/pg_restore` on this workstation. A second post-migration snapshot is stored at `/home/ibrahim/Projects/ZanNext.archive/zannext-post-hardening-20261208.dump` with mode 0600; its archive listing was verified.

### Applied migration

`services/api/migrations/000_baseline.sql` is a schema-only snapshot of the inspected 16-table pre-hardening database. `20261208_001_integrity_and_query_indexes.sql` adds case-insensitive email enforcement, one-review-per-buyer/product enforcement, rating and order/product checks, and query indexes. `20261208_002_cart_items.sql` adds a persistent per-user cart with stock-bounded quantities. `20261208_003_token_lookup.sql` adds the deterministic token selector and supporting indexes for refresh/reset-token lookup. All three incremental migrations are recorded in `schema_migrations`. The migrations do not delete legacy user, order, product, or review records.

For a new environment, run `python bootstrap_db.py` from `services/api`; it loads this baseline and applies all incremental migrations. The older `apps/mobile/migration/schema.sql` remains a historical 14-table reference and is not the current bootstrap path.

## 8. Required future schema work

1. Keep the 16-table baseline and three incremental migrations in sync with future schema changes; add automated drift checks for columns, indexes, constraints, and migration idempotency.
2. Add explicit lifecycle rules for user verification and passwordless/external-auth accounts.
3. Decide whether legacy reviews without delivered-order evidence should remain displayed, be marked imported/unverified, or be excluded from rating aggregates.
4. Add a normalized notification type constraint and a foreign key for `notifications.product_id` if deletion semantics are agreed.
5. Add a normalized notification type constraint and review whether order status values need a database-level enum/check in addition to API transition validation.
6. Configure automated encrypted backups, retention, off-host copies, restore monitoring, and recurring restore drills. The initial restore drill passed, but no automated backup schedule is configured.
