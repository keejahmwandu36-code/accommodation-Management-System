import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class Migrations {
  static Future<void> onCreate(Database db) async {
    final b = db.batch();
    b.execute('CREATE TABLE administrators (id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL, full_name TEXT NOT NULL, role TEXT NOT NULL DEFAULT \'ADMIN\', is_active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL)');
    b.execute('CREATE TABLE houses (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL UNIQUE, code TEXT, notes TEXT, created_at TEXT NOT NULL)');
    b.execute('CREATE TABLE rooms (id INTEGER PRIMARY KEY AUTOINCREMENT, house_id INTEGER NOT NULL REFERENCES houses(id) ON DELETE RESTRICT, room_number TEXT NOT NULL, max_occupants INTEGER NOT NULL CHECK (max_occupants > 0), created_at TEXT NOT NULL, UNIQUE (house_id, room_number))');
    b.execute('CREATE INDEX idx_rooms_house ON rooms(house_id)');
    b.execute('CREATE TABLE students (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id TEXT NOT NULL UNIQUE, full_name TEXT NOT NULL, gender TEXT, phone TEXT, category TEXT NOT NULL CHECK (category IN (\'FULL_TIME\',\'DISTANCE\')), registration_date TEXT NOT NULL, accommodation_status TEXT NOT NULL DEFAULT \'NOT_ACCOMMODATED\', is_active INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL)');
    b.execute('CREATE INDEX idx_students_category ON students(category)');
    b.execute('CREATE TABLE room_allocations (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, room_id INTEGER NOT NULL REFERENCES rooms(id) ON DELETE RESTRICT, allocated_at TEXT NOT NULL, ended_at TEXT, ended_reason TEXT, allocated_by INTEGER REFERENCES administrators(id))');
    b.execute('CREATE INDEX idx_alloc_room_active ON room_allocations(room_id, ended_at)');
    b.execute('CREATE INDEX idx_alloc_student ON room_allocations(student_id)');
    b.execute('CREATE TABLE accommodation_periods (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, start_date TEXT NOT NULL, end_date TEXT NOT NULL, status TEXT NOT NULL DEFAULT \'DRAFT\' CHECK (status IN (\'DRAFT\',\'ACTIVE\',\'CLOSED\')), created_at TEXT NOT NULL)');
    b.execute('CREATE INDEX idx_periods_status ON accommodation_periods(status)');
    b.execute('CREATE TABLE period_participants (id INTEGER PRIMARY KEY AUTOINCREMENT, period_id INTEGER NOT NULL REFERENCES accommodation_periods(id) ON DELETE CASCADE, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, confirmed INTEGER NOT NULL DEFAULT 1, created_at TEXT NOT NULL, UNIQUE (period_id, student_id))');
    b.execute('CREATE TABLE residential_periods (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, start_date TEXT NOT NULL, end_date TEXT NOT NULL, status TEXT NOT NULL DEFAULT \'DRAFT\' CHECK (status IN (\'DRAFT\',\'ACTIVE\',\'CLOSED\')), created_at TEXT NOT NULL)');
    b.execute('CREATE TABLE residential_participants (id INTEGER PRIMARY KEY AUTOINCREMENT, residential_period_id INTEGER NOT NULL REFERENCES residential_periods(id) ON DELETE CASCADE, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, fee_due REAL NOT NULL DEFAULT 0, created_at TEXT NOT NULL, UNIQUE (residential_period_id, student_id))');
    b.execute('CREATE TABLE daily_stays (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, room_id INTEGER NOT NULL REFERENCES rooms(id) ON DELETE RESTRICT, arrival_date TEXT NOT NULL, departure_date TEXT NOT NULL, daily_rate REAL NOT NULL CHECK (daily_rate >= 0), billable_days INTEGER NOT NULL, total_amount REAL NOT NULL, amount_paid REAL NOT NULL DEFAULT 0, created_at TEXT NOT NULL)');
    b.execute('CREATE INDEX idx_daily_student ON daily_stays(student_id)');
    b.execute('CREATE TABLE payment_categories (code TEXT PRIMARY KEY, label TEXT NOT NULL)');
    b.execute('CREATE TABLE payments (id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE RESTRICT, category TEXT NOT NULL REFERENCES payment_categories(code), period_id INTEGER REFERENCES accommodation_periods(id), residential_id INTEGER REFERENCES residential_periods(id), daily_stay_id INTEGER REFERENCES daily_stays(id), period_label TEXT, amount_due REAL NOT NULL DEFAULT 0, amount_paid REAL NOT NULL DEFAULT 0, payment_date TEXT, payment_method TEXT, status TEXT NOT NULL DEFAULT \'NOT_PAID\' CHECK (status IN (\'PAID\',\'NOT_PAID\',\'PARTIALLY_PAID\')), recorded_by INTEGER REFERENCES administrators(id), created_at TEXT NOT NULL, updated_at TEXT NOT NULL)');
    b.execute('CREATE INDEX idx_payments_student ON payments(student_id)');
    b.execute('CREATE INDEX idx_payments_category ON payments(category)');
    b.execute('CREATE INDEX idx_payments_status ON payments(status)');
    b.execute('CREATE INDEX idx_payments_period ON payments(period_id)');
    b.execute('CREATE TABLE activity_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, admin_id INTEGER REFERENCES administrators(id), action TEXT NOT NULL, entity TEXT, entity_id INTEGER, details TEXT, created_at TEXT NOT NULL)');
    b.execute('CREATE INDEX idx_logs_created ON activity_logs(created_at)');
    await b.commit(noResult: true);
  }
}
