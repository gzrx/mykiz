-- 011_create_complaint_events.sql
-- Append-only audit trail for complaint lifecycle events. Each row records
-- who did what and, for status changes, the transition and any note.

CREATE TABLE IF NOT EXISTS complaint_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    complaint_id UUID NOT NULL REFERENCES complaints(id) ON DELETE CASCADE,
    actor_id UUID NOT NULL REFERENCES users(id),
    actor_role VARCHAR(20) NOT NULL,
    event_type VARCHAR(20) NOT NULL
        CHECK (event_type IN ('created', 'updated', 'status_changed')),
    from_status VARCHAR(20),
    to_status VARCHAR(20),
    note VARCHAR(1000),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_complaint_events_complaint
    ON complaint_events(complaint_id, created_at);
