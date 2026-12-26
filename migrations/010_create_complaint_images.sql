-- 010_create_complaint_images.sql
-- Ordered images attached to a complaint (max 5 enforced in the app layer).
-- Objects live in MinIO; this table stores their keys and display order.
-- Migrates the legacy single complaints.image_key into position 0, then
-- drops the legacy column.

CREATE TABLE IF NOT EXISTS complaint_images (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    complaint_id UUID NOT NULL REFERENCES complaints(id) ON DELETE CASCADE,
    object_key TEXT NOT NULL,
    position SMALLINT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (complaint_id, position)
);

CREATE INDEX IF NOT EXISTS idx_complaint_images_complaint
    ON complaint_images(complaint_id);

-- Backfill the legacy single image, guarded so re-runs are safe.
INSERT INTO complaint_images (complaint_id, object_key, position)
SELECT id, image_key, 0 FROM complaints
WHERE image_key IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM complaint_images ci WHERE ci.complaint_id = complaints.id
  );

ALTER TABLE complaints DROP COLUMN IF EXISTS image_key;
