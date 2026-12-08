-- Persistent buyer cart. All prices and stock remain authoritative in products.
CREATE TABLE cart_items (
    id text PRIMARY KEY,
    user_id text NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    product_id text NOT NULL REFERENCES products(id) ON DELETE CASCADE,
    quantity integer NOT NULL DEFAULT 1 CHECK (quantity BETWEEN 1 AND 99),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT cart_items_user_product_uq UNIQUE (user_id, product_id)
);

CREATE INDEX idx_cart_items_user_updated
    ON cart_items (user_id, updated_at DESC);

INSERT INTO schema_migrations (version)
VALUES ('20261208_002_cart_items')
ON CONFLICT (version) DO NOTHING;
