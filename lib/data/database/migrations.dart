import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class Migrations {
  static Future<void> onCreate(Database db) async {
    final b = db.batch();
    b.execute('CREATE TABLE IF NOT EXISTS administrators (id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL, full_name TEXT NOT NULL, role TEXT NOT NULL DEFAULT \'ADMIN\', is_active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL)');
    b.execute('CREATE TABLE IF NOT EXISTS houses (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL UNIQUE, code TEXT, notes TEXT, created_at TEXT NOT NULL)');
    b.execute('CREATE TABLE IF NOT EXISTS rooms (id INTEGER PRIMARY KEY AUTOINCREMENT, house_id INTEGER NOT NULL REFERENCES houses(id) ON DELETE RESTRICT, room_number TEXT NOT NULL, max_occupants INTEGER NOT NULL CHECK (max_occupants > 0), created_at TEXT NOT NULL, UNIQUE (house_id, room_number))');
    b.execute('CREATE TABLE IF NOT EXISTS students (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id TEXT NOT NULL UNIQUE, full_name TEXT NOT NULL, gender TEXT, phone TEXT, category TEXT NOT NULL CHECK (category IN (\'FULL_TIME\',\'DISTANCE\')), registration_date TEXT NOT NULL, accommodation_status TEXT NOT NULL DEFAULT \'NOT_ACCOMMODATED\', is_active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL)');
    b.execute('CREATE TABLE IF NOT EXISTS room_allocations (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, room_id INTEGER NOT NULL REFERENCES rooms(id) ON DELETE RESTRICT, allocated_at TEXT NOT NULL, ended_at TEXT, ended_reason TEXT, allocated_by INTEGER REFERENCES administrators(id))');
    b.execute('CREATE TABLE IF NOT EXISTS accommodation_periods (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, start_date TEXT NOT NULL, end_date TEXT NOT NULL, status TEXT NOT NULL DEFAULT \'DRAFT\' CHECK (status IN (\'DRAFT\',\'ACTIVE\',\'CLOSED\')), created_at TEXT NOT NULL)');
    b.execute('CREATE TABLE IF NOT EXISTS period_participants (id INTEGER PRIMARY KEY AUTOINCREMENT, period_id INTEGER NOT NULL REFERENCES accommodation_periods(id) ON DELETE CASCADE, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, confirmed INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL, UNIQUE (period_id, student_id))');
    b.execute('CREATE TABLE IF NOT EXISTS residential_periods (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, start_date TEXT NOT NULL, end_date TEXT NOT NULL, status TEXT NOT NULL DEFAULT \'DRAFT\' CHECK (status IN (\'DRAFT\',\'ACTIVE\',\'CLOSED\')), created_at TEXT NOT NULL)');
    b.execute('CREATE TABLE IF NOT EXISTS residential_participants (id INTEGER PRIMARY KEY AUTOINCREMENT, residential_period_id INTEGER NOT NULL REFERENCES residential_periods(id) ON DELETE CASCADE, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, fee_due REAL NOT NULL DEFAULT 0, created_at TEXT NOT NULL, UNIQUE (residential_period_id, student_id))');
    b.execute('CREATE TABLE IF NOT EXISTS daily_stays (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, room_id INTEGER NOT NULL REFERENCES rooms(id) ON DELETE RESTRICT, arrival_date TEXT NOT NULL, departure_date TEXT NOT NULL, daily_rate REAL NOT NULL CHECK (daily_rate >= 0), billable_days INTEGER NOT NULL, total_amount REAL NOT NULL, amount_paid REAL NOT NULL DEFAULT 0, created_at TEXT NOT NULL)');
    b.execute('CREATE TABLE IF NOT EXISTS payment_categories (code TEXT PRIMARY KEY, label TEXT NOT NULL)');
    b.execute('CREATE TABLE IF NOT EXISTS payments (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, category TEXT NOT NULL REFERENCES payment_categories(code), period_id INTEGER REFERENCES accommodation_periods(id), residential_id INTEGER REFERENCES residential_periods(id), daily_stay_id INTEGER REFERENCES daily_stays(id), period_label TEXT, amount_due REAL NOT NULL DEFAULT 0, amount_paid REAL NOT NULL DEFAULT 0, payment_date TEXT, payment_method TEXT, status TEXT NOT NULL DEFAULT \'NOT_PAID\' CHECK (status IN (\'PAID\',\'NOT_PAID\',\'PARTIALLY_PAID\')), recorded_by INTEGER REFERENCES administrators(id), created_at TEXT NOT NULL, updated_at TEXT NOT NULL)');
    b.execute('CREATE TABLE IF NOT EXISTS activity_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, admin_id INTEGER REFERENCES administrators(id), action TEXT NOT NULL, entity TEXT, entity_id INTEGER, details TEXT, created_at TEXT NOT NULL)');
    await b.commit(noResult: true);

    await ensureIndexes(db);
  }

  /// Safe, idempotent index creation. Runs on fresh AND existing databases.
  static Future<void> ensureIndexes(Database db) async {
    final b = db.batch();
    // Existing basic indexes
    b.execute('CREATE INDEX IF NOT EXISTS idx_rooms_house ON rooms(house_id)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_students_category ON students(category)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_alloc_room_active ON room_allocations(room_id, ended_at)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_alloc_student ON room_allocations(student_id)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_periods_status ON accommodation_periods(status)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_daily_student ON daily_stays(student_id)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_payments_student ON payments(student_id)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_payments_category ON payments(category)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_payments_status ON payments(status)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_payments_period ON payments(period_id)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_logs_created ON activity_logs(created_at)');

    // --- NEW performance indexes ---
    // Dashboard: count paid/not-paid fast
    b.execute('CREATE INDEX IF NOT EXISTS idx_payments_status_category ON payments(status, category)');
    // Payment filters by student + status
    b.execute('CREATE INDEX IF NOT EXISTS idx_payments_student_status ON payments(student_id, status)');
    // Student list filter / sort
    b.execute('CREATE INDEX IF NOT EXISTS idx_students_active_name ON students(is_active, full_name)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_students_category_active ON students(category, is_active)');
    // Unpaid dashboard query: partial index for not-paid rows only
    b.execute("CREATE INDEX IF NOT EXISTS idx_payments_unpaid ON payments(student_id, amount_due, amount_paid) WHERE status != 'PAID'");
    // Room occupancy counts
    b.execute('CREATE INDEX IF NOT EXISTS idx_alloc_room_open ON room_allocations(room_id) WHERE ended_at IS NULL');
    // Activity log ordered
    b.execute('CREATE INDEX IF NOT EXISTS idx_logs_id_desc ON activity_logs(id DESC)');
    // Period + participant joins
    b.execute('CREATE INDEX IF NOT EXISTS idx_period_part_period ON period_participants(period_id, student_id)');
    b.execute('CREATE INDEX IF NOT EXISTS idx_res_part_period ON residential_participants(residential_period_id, student_id)');
    await b.commit(noResult: true);
  }

  /// Safe, idempotent migration adding gender to houses + DB triggers.
  static Future<void> ensureGenderSchema(Database db) async {
    // 1. Add gender column to houses if missing
    final houseCols = await db.rawQuery("PRAGMA table_info(houses)");
    final hasHouseGender =
        houseCols.any((c) => (c['name'] as String) == 'gender');
    if (!hasHouseGender) {
      await db.execute('ALTER TABLE houses ADD COLUMN gender TEXT');
    }

    // 2. Ensure students gender column exists
    final studentCols = await db.rawQuery("PRAGMA table_info(students)");
    final hasStudentGender =
        studentCols.any((c) => (c['name'] as String) == 'gender');
    if (!hasStudentGender) {
      await db.execute('ALTER TABLE students ADD COLUMN gender TEXT');
    }

    // 3. Index for fast filtering
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_houses_gender ON houses(gender)');

    // 4. DB-level enforcement trigger: student gender must match house gender
    await db.execute('DROP TRIGGER IF EXISTS trg_alloc_gender_check');
    await db.execute("""
      CREATE TRIGGER trg_alloc_gender_check
      BEFORE INSERT ON room_allocations
      FOR EACH ROW
      BEGIN
        SELECT CASE
          WHEN (
            (SELECT gender FROM students WHERE id = NEW.student_id) IS NOT NULL
            AND (SELECT h.gender FROM rooms r
                   JOIN houses h ON h.id = r.house_id
                  WHERE r.id = NEW.room_id) IS NOT NULL
            AND (SELECT gender FROM students WHERE id = NEW.student_id) <>
                (SELECT h.gender FROM rooms r
                   JOIN houses h ON h.id = r.house_id
                  WHERE r.id = NEW.room_id)
          ) THEN
            RAISE(ABORT, 'GENDER_MISMATCH: student gender does not match house gender')
        END;
      END;
    """);

    // 5. Trigger that prevents changing a student's gender to mismatch while allocated
    await db.execute('DROP TRIGGER IF EXISTS trg_student_gender_check');
    await db.execute("""
      CREATE TRIGGER trg_student_gender_check
      BEFORE UPDATE OF gender ON students
      FOR EACH ROW
      WHEN NEW.gender IS NOT NULL
      BEGIN
        SELECT CASE
          WHEN EXISTS (
            SELECT 1 FROM room_allocations a
              JOIN rooms r ON r.id = a.room_id
              JOIN houses h ON h.id = r.house_id
             WHERE a.student_id = NEW.id
               AND a.ended_at IS NULL
               AND h.gender IS NOT NULL
               AND h.gender <> NEW.gender
          ) THEN
            RAISE(ABORT, 'GENDER_MISMATCH: cannot change gender while allocated to opposite-gender house')
        END;
      END;
    """);
  }


  /// Additive migration: closed_at column + per-season indexes.
  /// Safe on existing DBs — only adds what's missing.
  static Future<void> ensurePaymentSeasonSchema(Database db) async {
    final cols = await db.rawQuery("PRAGMA table_info(accommodation_periods)");
    final hasClosedAt = cols.any((c) => (c['name'] as String) == 'closed_at');
    if (!hasClosedAt) {
      await db.execute('ALTER TABLE accommodation_periods ADD COLUMN closed_at TEXT');
    }
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_payments_period_status ON payments(period_id, status)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_payments_period_student ON payments(period_id, student_id)');
  }

}
