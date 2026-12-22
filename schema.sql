PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS administrators (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'ADMIN',
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS houses (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE,
  code TEXT,
  notes TEXT,
  created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS rooms (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  house_id INTEGER NOT NULL REFERENCES houses(id) ON DELETE RESTRICT,
  room_number TEXT NOT NULL,
  max_occupants INTEGER NOT NULL CHECK (max_occupants > 0),
  created_at TEXT NOT NULL,
  UNIQUE (house_id, room_number)
);
CREATE INDEX IF NOT EXISTS idx_rooms_house ON rooms(house_id);

CREATE TABLE IF NOT EXISTS students (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  student_id TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL,
  gender TEXT,
  phone TEXT,
  category TEXT NOT NULL CHECK (category IN ('FULL_TIME','DISTANCE')),
  registration_date TEXT NOT NULL,
  accommodation_status TEXT NOT NULL DEFAULT 'NOT_ACCOMMODATED',
  is_active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_students_category ON students(category);

CREATE TABLE IF NOT EXISTS room_allocations (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT,
  room_id INTEGER NOT NULL REFERENCES rooms(id) ON DELETE RESTRICT,
  allocated_at TEXT NOT NULL,
  ended_at TEXT,
  ended_reason TEXT,
  allocated_by INTEGER REFERENCES administrators(id)
);
CREATE INDEX IF NOT EXISTS idx_alloc_room_active ON room_allocations(room_id, ended_at);
CREATE INDEX IF NOT EXISTS idx_alloc_student ON room_allocations(student_id);

CREATE TABLE IF NOT EXISTS accommodation_periods (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  start_date TEXT NOT NULL,
  end_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','ACTIVE','CLOSED')),
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_periods_status ON accommodation_periods(status);

CREATE TABLE IF NOT EXISTS period_participants (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  period_id INTEGER NOT NULL REFERENCES accommodation_periods(id) ON DELETE CASCADE,
  student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT,
  confirmed INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL,
  UNIQUE (period_id, student_id)
);

CREATE TABLE IF NOT EXISTS residential_periods (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  start_date TEXT NOT NULL,
  end_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','ACTIVE','CLOSED')),
  created_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS residential_participants (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  residential_period_id INTEGER NOT NULL REFERENCES residential_periods(id) ON DELETE CASCADE,
  student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT,
  fee_due REAL NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL,
  UNIQUE (residential_period_id, student_id)
);

CREATE TABLE IF NOT EXISTS daily_stays (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT,
  room_id INTEGER NOT NULL REFERENCES rooms(id) ON DELETE RESTRICT,
  arrival_date TEXT NOT NULL,
  departure_date TEXT NOT NULL,
  daily_rate REAL NOT NULL CHECK (daily_rate >= 0),
  billable_days INTEGER NOT NULL,
  total_amount REAL NOT NULL,
  amount_paid REAL NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_daily_student ON daily_stays(student_id);

CREATE TABLE IF NOT EXISTS payment_categories (
  code TEXT PRIMARY KEY,
  label TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT,
  category TEXT NOT NULL REFERENCES payment_categories(code),
  period_id INTEGER REFERENCES accommodation_periods(id),
  residential_id INTEGER REFERENCES residential_periods(id),
  daily_stay_id INTEGER REFERENCES daily_stays(id),
  period_label TEXT,
  amount_due REAL NOT NULL DEFAULT 0,
  amount_paid REAL NOT NULL DEFAULT 0,
  payment_date TEXT,
  payment_method TEXT,
  status TEXT NOT NULL DEFAULT 'NOT_PAID'
    CHECK (status IN ('PAID','NOT_PAID','PARTIALLY_PAID')),
  recorded_by INTEGER REFERENCES administrators(id),
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_payments_student ON payments(student_id);
CREATE INDEX IF NOT EXISTS idx_payments_category ON payments(category);
CREATE INDEX IF NOT EXISTS idx_payments_status ON payments(status);
CREATE INDEX IF NOT EXISTS idx_payments_period ON payments(period_id);

CREATE TABLE IF NOT EXISTS activity_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  admin_id INTEGER REFERENCES administrators(id),
  action TEXT NOT NULL,
  entity TEXT,
  entity_id INTEGER,
  details TEXT,
  created_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_logs_created ON activity_logs(created_at);

INSERT OR IGNORE INTO payment_categories(code,label) VALUES
  ('THREE_MONTH_FIXED','Three-Month Fixed'),
  ('RESIDENTIAL_MONTHLY','Residential Monthly'),
  ('DAILY_ACCOMMODATION','Daily Accommodation');
