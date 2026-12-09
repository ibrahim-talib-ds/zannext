-- Preserve the full Zanzibar/Tanzania administrative hierarchy on saved addresses and profiles.
ALTER TABLE addresses ADD COLUMN IF NOT EXISTS region text;
ALTER TABLE users ADD COLUMN IF NOT EXISTS region text;

INSERT INTO schema_migrations (version)
VALUES ('20261209_004_zanzibar_location_region')
ON CONFLICT (version) DO NOTHING;
