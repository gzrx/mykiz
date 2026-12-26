-- 013_create_faculties_programmes.sql
-- Reference tables driving the faculty -> programme dependent dropdowns.
-- Seeded with real UKM Bangi-campus faculties and undergraduate programmes.
-- Profile stores the selected names (denormalized); these tables validate input
-- and populate the dropdowns.

CREATE TABLE faculties (
    id   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(200) NOT NULL UNIQUE
);

CREATE TABLE programmes (
    id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    faculty_id UUID NOT NULL REFERENCES faculties(id),
    name       VARCHAR(200) NOT NULL,
    UNIQUE (faculty_id, name)
);

CREATE INDEX idx_programmes_faculty ON programmes(faculty_id);

-- --- Seed faculties (fixed UUIDs for idempotent programme linkage) ---
INSERT INTO faculties (id, name) VALUES
    ('00000000-0000-4000-f000-000000000001', 'Faculty of Education'),
    ('00000000-0000-4000-f000-000000000002', 'Faculty of Economics and Management'),
    ('00000000-0000-4000-f000-000000000003', 'Faculty of Engineering and Built Environment'),
    ('00000000-0000-4000-f000-000000000004', 'Faculty of Information Science and Technology'),
    ('00000000-0000-4000-f000-000000000005', 'Faculty of Science and Technology'),
    ('00000000-0000-4000-f000-000000000006', 'Faculty of Social Sciences and Humanities'),
    ('00000000-0000-4000-f000-000000000007', 'Faculty of Islamic Studies'),
    ('00000000-0000-4000-f000-000000000008', 'Faculty of Law')
ON CONFLICT (id) DO NOTHING;

-- --- Seed programmes ---
INSERT INTO programmes (faculty_id, name) VALUES
    -- Education
    ('00000000-0000-4000-f000-000000000001', 'Special Education'),
    ('00000000-0000-4000-f000-000000000001', 'Sports & Recreation'),
    ('00000000-0000-4000-f000-000000000001', 'Teaching of English as a Second Language (TESL)'),
    -- Economics and Management
    ('00000000-0000-4000-f000-000000000002', 'Business Administration'),
    ('00000000-0000-4000-f000-000000000002', 'Economics'),
    ('00000000-0000-4000-f000-000000000002', 'Entrepreneurship & Innovation'),
    -- Engineering and Built Environment
    ('00000000-0000-4000-f000-000000000003', 'Architecture'),
    ('00000000-0000-4000-f000-000000000003', 'Chemical Engineering'),
    ('00000000-0000-4000-f000-000000000003', 'Civil Engineering'),
    ('00000000-0000-4000-f000-000000000003', 'Electrical and Electronic Engineering'),
    ('00000000-0000-4000-f000-000000000003', 'Mechanical Engineering'),
    -- Information Science and Technology
    ('00000000-0000-4000-f000-000000000004', 'Computer Science'),
    ('00000000-0000-4000-f000-000000000004', 'Information System'),
    ('00000000-0000-4000-f000-000000000004', 'Information Technology'),
    ('00000000-0000-4000-f000-000000000004', 'Multimedia System'),
    -- Science and Technology
    ('00000000-0000-4000-f000-000000000005', 'Actuarial Science'),
    ('00000000-0000-4000-f000-000000000005', 'Biochemistry'),
    ('00000000-0000-4000-f000-000000000005', 'Bioinformatics'),
    ('00000000-0000-4000-f000-000000000005', 'Biology'),
    ('00000000-0000-4000-f000-000000000005', 'Chemistry'),
    ('00000000-0000-4000-f000-000000000005', 'Mathematics'),
    ('00000000-0000-4000-f000-000000000005', 'Physics'),
    ('00000000-0000-4000-f000-000000000005', 'Statistics'),
    -- Social Sciences and Humanities
    ('00000000-0000-4000-f000-000000000006', 'Development Science'),
    ('00000000-0000-4000-f000-000000000006', 'English Language Studies'),
    ('00000000-0000-4000-f000-000000000006', 'Geography'),
    ('00000000-0000-4000-f000-000000000006', 'Media Communications'),
    ('00000000-0000-4000-f000-000000000006', 'Psychology'),
    ('00000000-0000-4000-f000-000000000006', 'Social Work'),
    -- Islamic Studies
    ('00000000-0000-4000-f000-000000000007', 'Al-Quran & Al-Sunnah Studies'),
    ('00000000-0000-4000-f000-000000000007', 'Arabic Studies and Islamic Civilization'),
    ('00000000-0000-4000-f000-000000000007', 'Da''wah and Leadership Studies'),
    ('00000000-0000-4000-f000-000000000007', 'Shariah'),
    ('00000000-0000-4000-f000-000000000007', 'Theology and Philosophy'),
    -- Law
    ('00000000-0000-4000-f000-000000000008', 'Law')
ON CONFLICT (faculty_id, name) DO NOTHING;
