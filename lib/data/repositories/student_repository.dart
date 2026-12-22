import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../data/database/app_database.dart';
import '../models/student.dart';

class StudentRepository {
  Future<List<Student>> list({String? query, String? category, bool? active}) async {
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

    final rows = await db.query(
      'students',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'full_name COLLATE NOCASE',
    );
    return rows.map(Student.fromMap).toList();
  }

  Future<int> create({
    required String studentId,
    required String fullName,
    String? gender,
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
    String? gender,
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
    await db.update(
      'students',
      {'is_active': active ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> hasActiveAllocation(int id) async {
    final db = AppDatabase.instance.db;
    final r = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM room_allocations WHERE student_id = ? AND ended_at IS NULL',
        [id]);
    return ((r.first['c'] as int?) ?? 0) > 0;
  }
}
