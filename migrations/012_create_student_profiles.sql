-- 012_create_student_profiles.sql
-- Per-student profile record (1:1 with users where role = 'student').
-- Keeps the users table lean and isolates personal data (PII) in one place.
-- Accommodation is NOT stored here: block/room/bed and residency are derived
-- read-only from accommodation_applications (single source of truth).

CREATE TABLE student_profiles (
    user_id          UUID PRIMARY KEY REFERENCES users(id),
    email            VARCHAR(200) NOT NULL,
    phone            VARCHAR(30),
    nationality      VARCHAR(100),
    id_document      VARCHAR(50),
    id_document_type VARCHAR(10)
        CHECK (id_document_type IS NULL OR id_document_type IN ('nric', 'passport')),
    programme        VARCHAR(200),
    faculty          VARCHAR(200),
    study_level      VARCHAR(20)
        CHECK (study_level IS NULL OR study_level IN
            ('foundation', 'diploma', 'undergraduate', 'postgraduate')),
    study_year       INT,
    study_semester   INT,
    photo_key        VARCHAR(255),
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Backfill a profile row for every existing student so current accounts and
-- any JOINs keep working. Derives a placeholder UKM email from the matric.
-- Uses INSERT ... SELECT so it is a no-op on a fresh database (where the seed
-- runs after migrations) and cannot violate the user_id foreign key.
INSERT INTO student_profiles (user_id, email)
SELECT id, LOWER(identifier) || '@siswa.ukm.edu.my'
FROM users
WHERE role = 'student'
ON CONFLICT (user_id) DO NOTHING;
