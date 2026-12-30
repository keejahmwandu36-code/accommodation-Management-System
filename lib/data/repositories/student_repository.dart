import '../../data/database/app_database.dart';
import '../models/student.dart';

class StudentPage {
  final List<Student> items;
  final int total;
  const StudentPage(this.items, this.total);
}

class StudentRepository {
  Future<StudentPage> list({
    String? query,
    String? category,
    bool? active,
    int limit = 50,
    int offset = 0,
  }) async {
    final db = AppDatabase.instance.db;
    final where = <String>[];
    final args = <Object?>[];

    if (query != null && query.trim().isNotEmpty) {
      where.add('(student_id LIKE ? OR full_name LIKE ?)');
      final q = '%${query.trim()}%';
      args.add(q);
      args.add(q);
    }
    if (category != null && category.isNotEmpty) {
      where.add('category = ?');
      args.add(category);
    }
    if (active != null) {
      where.add('is_active = ?');
      args.add(active ? 1 : 0);
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    final countRow = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM students $whereSql',
      args,
    );
    final total = (countRow.first['c'] as int?) ?? 0;

    final rows = await db.query(
      'students',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'full_name COLLATE NOCASE',
      limit: limit,
      offset: offset,
    );
    return StudentPage(rows.map(Student.fromMap).toList(), total);
  }

  Future<List<Student>> all() async {
    final db = AppDatabase.instance.db;
    final rows = await db.query(
      'students',
      where: 'is_active = 1',
      orderBy: 'full_name COLLATE NOCASE',
    );
    return rows.map(Student.fromMap).toList();
  }

  Future<int> create({
    required String studentId,
    required String fullName,
    required String gender,
    String? phone,
    required String category,
    required String registrationDate,
  }) async {
    final db = AppDatabase.instance.db;
    return db.insert('students', {
      'student_id': studentId.trim(),
      'full_name': fullName.trim(),
      'gender': gender,
      'phone': phone?.trim(),
      'category': category,
      'registration_date': registrationDate,
      'accommodation_status': 'NOT_ACCOMMODATED',
      'is_active': 1,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> update({
    required int id,
    required String studentId,
    required String fullName,
    required String gender,
    String? phone,
    required String category,
    required String registrationDate,
  }) async {
    final db = AppDatabase.instance.db;
    await db.update(
      'students',
      {
        'student_id': studentId.trim(),
        'full_name': fullName.trim(),
        'gender': gender,
        'phone': phone?.trim(),
        'category': category,
        'registration_date': registrationDate,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setActive(int id, bool active) async {
    final db = AppDatabase.instance.db;
    await db.update('students', {'is_active': active ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<bool> hasActiveAllocation(int id) async {
    final db = AppDatabase.instance.db;
    final r = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM room_allocations WHERE student_id = ? AND ended_at IS NULL',
        [id]);
    return ((r.first['c'] as int?) ?? 0) > 0;
  }

  Future<List<Student>> listUnclassifiedGender() async {
    final db = AppDatabase.instance.db;
    final rows = await db.query('students',
        where: 'gender IS NULL', orderBy: 'full_name COLLATE NOCASE');
    return rows.map(Student.fromMap).toList();
  }

  /// Fast search — used by the Room Allocation student picker.
  /// Matches full name, first name, surname, or student ID. Max 20 rows.
  Future<List<Student>> search(String query, {int limit = 20}) async {
    final db = AppDatabase.instance.db;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final like = '%$q%';
    final rows = await db.rawQuery('''
      SELECT * FROM students
      WHERE is_active = 1
        AND (LOWER(student_id) LIKE ? OR LOWER(full_name) LIKE ?)
      ORDER BY full_name COLLATE NOCASE
      LIMIT ?
    ''', [like, like, limit]);
    return rows.map(Student.fromMap).toList();
  }


  /// Register a student AND optionally allocate a room in ONE transaction.
  /// If roomId is provided, the student is marked ACCOMMODATED and a
  /// room_allocations row is created. If anything fails, both roll back.
  Future<int> registerWithAllocation({
    required String studentId,
    required String fullName,
    required String gender,
    String? phone,
    required String category,
    required String registrationDate,
    int? roomId,
    int? adminId,
  }) async {
    final db = AppDatabase.instance.db;
    return db.transaction<int>((txn) async {
      // 1. Capacity + gender check (if allocating)
      if (roomId != null) {
        final roomRows = await txn.rawQuery('''
          SELECT r.max_occupants, h.gender AS house_gender,
                 (SELECT COUNT(*) FROM room_allocations a
                   WHERE a.room_id = r.id AND a.ended_at IS NULL) AS occupied
          FROM rooms r JOIN houses h ON h.id = r.house_id
          WHERE r.id = ?
        ''', [roomId]);
        if (roomRows.isEmpty) {
          throw Exception('Selected room does not exist.');
        }
        final maxOcc = roomRows.first['max_occupants'] as int;
        final occupied = roomRows.first['occupied'] as int;
        final houseGender = roomRows.first['house_gender'] as String?;
        if (occupied >= maxOcc) {
          throw Exception(
              'Room is FULL (\$occupied/\$maxOcc). Choose another room.');
        }
        if (houseGender != null && houseGender != gender) {
          throw Exception(
              'House gender (\$houseGender) does not match student gender (\$gender).');
        }
      }

      // 2. Insert student (accommodated if roomId given)
      final now = DateTime.now().toIso8601String();
      final studentPk = await txn.insert('students', {
        'student_id': studentId.trim(),
        'full_name': fullName.trim(),
        'gender': gender,
        'phone': phone?.trim(),
        'category': category,
        'registration_date': registrationDate,
        'accommodation_status':
            roomId == null ? 'NOT_ACCOMMODATED' : 'ACCOMMODATED',
        'is_active': 1,
        'created_at': now,
      });

      // 3. Insert allocation if requested
      if (roomId != null) {
        await txn.insert('room_allocations', {
          'student_id': studentPk,
          'room_id': roomId,
          'allocated_at': now,
          'allocated_by': adminId,
        });
      }
      return studentPk;
    });
  }

}
