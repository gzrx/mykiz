-- 006_create_announcement_images.sql
-- Ordered images attached to an announcement. Objects live in MinIO;
-- this table stores their keys and display order.

CREATE TABLE announcement_images (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    announcement_id UUID NOT NULL REFERENCES announcements(id) ON DELETE CASCADE,
    object_key TEXT NOT NULL,
    position SMALLINT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (announcement_id, position)
);

CREATE INDEX idx_announcement_images_announcement
    ON announcement_images(announcement_id);
