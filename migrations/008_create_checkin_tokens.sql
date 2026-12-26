-- 008_create_checkin_tokens.sql
-- One-time, short-lived tokens for admin-generated QR check-in/out.
-- The admin mints a token; the student scans and redeems it to commit
-- the check-in or check-out transition from their own session.

CREATE TABLE accommodation_checkin_tokens (
    token           VARCHAR(64) PRIMARY KEY,
    application_id  UUID NOT NULL REFERENCES accommodation_applications(id),
    action          VARCHAR(10) NOT NULL CHECK (action IN ('check_in', 'check_out')),
    status          VARCHAR(10) NOT NULL DEFAULT 'pending'
                    CHECK (status IN ('pending', 'used', 'expired')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at      TIMESTAMPTZ NOT NULL,
    used_at         TIMESTAMPTZ
);

CREATE INDEX idx_checkin_tokens_application
    ON accommodation_checkin_tokens(application_id);
