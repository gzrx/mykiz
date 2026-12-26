-- 014_create_places.sql
-- Directory module: campus/nearby places students can browse, with gallery
-- images. Places are soft-removed via is_active; images are hard-deleted.

CREATE TABLE places (
    id                UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name              TEXT NOT NULL,
    category          TEXT NOT NULL,
    short_description TEXT NOT NULL,
    full_description  TEXT NOT NULL,
    amenities         TEXT[] NOT NULL DEFAULT '{}',
    opening_hours     TEXT,
    contact_phone     TEXT,
    contact_website   TEXT,
    latitude          DOUBLE PRECISION NOT NULL,
    longitude         DOUBLE PRECISION NOT NULL,
    cover_object_key  TEXT,
    is_active         BOOLEAN NOT NULL DEFAULT TRUE,
    position          INTEGER NOT NULL DEFAULT 0,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_places_active ON places(is_active);

CREATE TABLE place_images (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    place_id   UUID NOT NULL REFERENCES places(id) ON DELETE CASCADE,
    object_key TEXT NOT NULL,
    position   SMALLINT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (place_id, position)
);

CREATE INDEX idx_place_images_place ON place_images(place_id);
