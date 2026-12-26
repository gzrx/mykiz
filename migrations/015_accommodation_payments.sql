-- 015_accommodation_payments.sql
-- Monthly-room overhaul + Stripe deposit fee ledger.
-- Destructive: clears existing accommodation applications (dev data; reseed).

DELETE FROM accommodation_checkin_tokens;
DELETE FROM accommodation_applications;

-- Reshape applications
ALTER TABLE accommodation_applications
  ADD COLUMN room_type VARCHAR(20) CHECK (room_type IN ('single','twin_sharing')),
  ADD COLUMN tenancy_start DATE,
  ADD COLUMN tenancy_end DATE;

ALTER TABLE accommodation_applications
  DROP CONSTRAINT IF EXISTS accommodation_applications_status_check;
ALTER TABLE accommodation_applications
  ADD CONSTRAINT accommodation_applications_status_check
  CHECK (status IN ('pending_payment','submitted','approved','checked_in','checked_out','rejected'));

DROP INDEX IF EXISTS idx_accom_app_type;
ALTER TABLE accommodation_applications
  DROP COLUMN IF EXISTS application_type,
  DROP COLUMN IF EXISTS room_type_preference,
  DROP COLUMN IF EXISTS preferred_block_id,
  DROP COLUMN IF EXISTS lifestyle_tags,
  DROP COLUMN IF EXISTS check_in_date,
  DROP COLUMN IF EXISTS check_out_date,
  DROP COLUMN IF EXISTS nightly_rate,
  DROP COLUMN IF EXISTS total_cost;

-- Fee ledger
CREATE TABLE accommodation_fees (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES accommodation_applications(id),
    student_id UUID NOT NULL REFERENCES users(id),
    kind VARCHAR(20) NOT NULL CHECK (kind IN ('deposit','monthly_rent')),
    period_month DATE,
    amount NUMERIC(10,2) NOT NULL,
    currency VARCHAR(3) NOT NULL DEFAULT 'myr',
    status VARCHAR(20) NOT NULL DEFAULT 'unpaid' CHECK (status IN ('unpaid','paid','refunded')),
    stripe_session_id TEXT,
    stripe_payment_intent_id TEXT,
    paid_at TIMESTAMPTZ,
    refunded_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (application_id, kind, period_month)
);
CREATE UNIQUE INDEX uniq_deposit_per_app ON accommodation_fees(application_id) WHERE kind = 'deposit';
CREATE INDEX idx_accom_fees_student ON accommodation_fees(student_id);
CREATE INDEX idx_accom_fees_app ON accommodation_fees(application_id);
