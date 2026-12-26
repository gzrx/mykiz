-- 009_create_booking_checkin_tokens.sql
-- One-time, short-lived tokens for admin-generated QR booking check-in.
-- The admin mints a token for a confirmed booking; the student scans and
-- redeems it to commit the check-in (booking -> completed) from their session.

CREATE TABLE booking_checkin_tokens (
    token       VARCHAR(64) PRIMARY KEY,
    booking_id  UUID NOT NULL REFERENCES bookings(id),
    status      VARCHAR(10) NOT NULL DEFAULT 'pending'
                CHECK (status IN ('pending', 'used', 'expired')),
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at  TIMESTAMPTZ NOT NULL,
    used_at     TIMESTAMPTZ
);

CREATE INDEX idx_booking_checkin_tokens_booking
    ON booking_checkin_tokens(booking_id);
