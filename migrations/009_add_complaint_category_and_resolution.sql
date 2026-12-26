-- 009_add_complaint_category_and_resolution.sql
-- Adds a triage category and an admin resolution note to complaints.

ALTER TABLE complaints
    ADD COLUMN IF NOT EXISTS category VARCHAR(30) NOT NULL DEFAULT 'other'
        CHECK (category IN ('plumbing', 'electrical', 'furniture',
                            'cleanliness', 'internet', 'safety', 'other'));

ALTER TABLE complaints
    ADD COLUMN IF NOT EXISTS resolution_note VARCHAR(1000);
