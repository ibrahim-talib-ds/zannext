-- Deterministic selectors let the API find a single high-entropy token before Argon2 verification.
ALTER TABLE auth_tokens ADD COLUMN token_lookup text;

CREATE UNIQUE INDEX auth_tokens_token_lookup_uq
    ON auth_tokens (token_lookup)
    WHERE token_lookup IS NOT NULL;

CREATE INDEX idx_auth_tokens_user_kind_expiry
    ON auth_tokens (user_id, kind, expires_at);

INSERT INTO schema_migrations (version)
VALUES ('20261208_003_token_lookup')
ON CONFLICT (version) DO NOTHING;
