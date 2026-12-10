CREATE TABLE IF NOT EXISTS profiles (
    uid text PRIMARY KEY,
    zone text NOT NULL DEFAULT 'America/Bogota'
);
CREATE TABLE IF NOT EXISTS habits (
    id uuid PRIMARY KEY,
    uid text NOT NULL REFERENCES profiles(uid),
    title text NOT NULL CHECK (char_length(title) BETWEEN 1 AND 70),
    category text NOT NULL CHECK (category IN ('wellness', 'learning', 'movement', 'routine')),
    weekdays smallint[] NOT NULL CHECK (cardinality(weekdays) BETWEEN 1 AND 7),
    reminder time,
    starts date NOT NULL,
    archived date,
    CHECK (archived IS NULL OR archived >= starts)
);
CREATE INDEX IF NOT EXISTS habits_uid_idx ON habits (uid);
CREATE TABLE IF NOT EXISTS completions (
    habit_id uuid NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
    day date NOT NULL,
    PRIMARY KEY (habit_id, day)
);
CREATE TABLE IF NOT EXISTS reminders (
    habit_id uuid NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
    day date NOT NULL,
    read boolean NOT NULL DEFAULT false,
    PRIMARY KEY (habit_id, day)
);
