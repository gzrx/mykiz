-- 007_accommodation_structure_active.sql
-- Adds soft-lifecycle flags so blocks/rooms/beds can be deactivated
-- (retired) without hard-deleting rows referenced by historical applications.

ALTER TABLE blocks ADD COLUMN is_active BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE rooms  ADD COLUMN is_active BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE beds   ADD COLUMN is_active BOOLEAN NOT NULL DEFAULT TRUE;

CREATE INDEX idx_blocks_active ON blocks(is_active);
CREATE INDEX idx_rooms_active  ON rooms(is_active);
CREATE INDEX idx_beds_active   ON beds(is_active);
