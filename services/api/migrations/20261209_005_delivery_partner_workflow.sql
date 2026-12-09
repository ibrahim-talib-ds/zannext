-- Courier onboarding and auditable handover workflow. No payment or wallet fields are introduced.
CREATE TABLE delivery_partners (
    user_id text PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'suspended', 'rejected')),
    vehicle_type text,
    approved_by text REFERENCES users(id),
    approved_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE orders
    ADD COLUMN delivery_partner_id text REFERENCES delivery_partners(user_id),
    ADD COLUMN delivery_status text NOT NULL DEFAULT 'not_requested' CHECK (delivery_status IN ('not_requested', 'requested', 'assigned', 'accepted', 'picked_up', 'out_for_delivery', 'delivered', 'failed', 'cancelled')),
    ADD COLUMN delivery_fee numeric(12,2) CHECK (delivery_fee IS NULL OR delivery_fee >= 0),
    ADD COLUMN delivery_fee_currency char(3) NOT NULL DEFAULT 'TZS',
    ADD COLUMN delivery_partner_notes text,
    ADD COLUMN delivery_requested_at timestamptz,
    ADD COLUMN delivery_accepted_at timestamptz,
    ADD COLUMN delivery_picked_up_at timestamptz,
    ADD COLUMN delivery_completed_at timestamptz,
    ADD COLUMN handover_code_hash text,
    ADD COLUMN handover_attempts integer NOT NULL DEFAULT 0 CHECK (handover_attempts BETWEEN 0 AND 5);

CREATE INDEX idx_delivery_partners_status ON delivery_partners(status, created_at);
CREATE INDEX idx_orders_delivery_partner_status ON orders(delivery_partner_id, delivery_status, created_at DESC);
CREATE INDEX idx_orders_delivery_queue ON orders(delivery_status, created_at) WHERE delivery_status IN ('requested', 'assigned');

INSERT INTO schema_migrations (version) VALUES ('20261209_005_delivery_partner_workflow') ON CONFLICT (version) DO NOTHING;
