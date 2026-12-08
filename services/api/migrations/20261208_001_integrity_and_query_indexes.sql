-- ZanNext live-schema hardening migration.
-- Apply only after reviewing the production snapshot and taking a backup.

CREATE TABLE IF NOT EXISTS schema_migrations (
    version text PRIMARY KEY,
    applied_at timestamptz NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS users_email_lower_uq
    ON users (lower(email));

CREATE UNIQUE INDEX IF NOT EXISTS reviews_product_reviewer_uq
    ON reviews (product_id, reviewer_id);

CREATE INDEX IF NOT EXISTS idx_auth_tokens_expiry
    ON auth_tokens (expires_at);

CREATE INDEX IF NOT EXISTS idx_auth_tokens_active_kind_expiry
    ON auth_tokens (kind, expires_at)
    WHERE revoked_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_products_status_category_created
    ON products (status, category, created_at DESC);

ALTER TABLE reviews
    ADD CONSTRAINT reviews_rating_range_ck
    CHECK (rating BETWEEN 1 AND 5);

ALTER TABLE products
    ADD CONSTRAINT products_active_price_positive_ck
    CHECK (status <> 'active' OR price > 0);

ALTER TABLE products
    ADD CONSTRAINT products_stock_nonnegative_ck
    CHECK (stock IS NULL OR stock >= 0);

ALTER TABLE orders
    ADD CONSTRAINT orders_price_nonnegative_ck
    CHECK (price IS NULL OR price >= 0);

ALTER TABLE orders
    ADD CONSTRAINT orders_total_items_positive_ck
    CHECK (total_items IS NULL OR total_items > 0);

INSERT INTO schema_migrations (version)
VALUES ('20261208_001_integrity_and_query_indexes')
ON CONFLICT (version) DO NOTHING;
