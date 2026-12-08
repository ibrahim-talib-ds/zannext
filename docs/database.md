# ZanNext — PostgreSQL Data Model

## 1. Database role

PostgreSQL is the primary persistent data store used by the FastAPI service. The Flutter application accesses application data through the API rather than connecting directly to PostgreSQL.

The schema below is derived from `apps/mobile/migration/schema.sql`. That file documents the Firestore-to-PostgreSQL migration baseline. The live database may contain additional tables or later changes; verify the live schema before running migrations or treating this list as exhaustive.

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

The API service owns database access and authorization. The mobile application should request data through authenticated API endpoints. The database enforces referential integrity where constraints are declared; the API must additionally enforce user ownership and administrator permissions for operations.
