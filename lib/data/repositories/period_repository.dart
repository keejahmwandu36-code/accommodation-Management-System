import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../data/database/app_database.dart';
import '../models/accommodation_period.dart';
import '../models/student.dart';

class PeriodRepository {
  Future<List<AccommodationPeriod>> list() async {
    final db = AppDatabase.instance.db;
    final rows = await db.query('accommodation_periods',
        orderBy: 'start_date DESC');
    return rows.map(AccommodationPeriod.fromMap).toList();
  }

  Future<int> create(String name, String startDate, String endDate) async {
    final db = AppDatabase.instance.db;
    return db.insert('accommodation_periods', {
      'name': name.trim(),
      'start_date': startDate,
      'end_date': endDate,
      'status': 'DRAFT',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Full-time students who are currently accommodated (candidates for returning).
  Future<List<Student>> accommodatedFullTimeStudents() async {
    final db = AppDatabase.instance.db;
    final rows = await db.query(
      'students',
      where: "category = 'FULL_TIME' AND is_active = 1 AND accommodation_status = 'ACCOMMODATED'",
      orderBy: 'full_name COLLATE NOCASE',
    );
    return rows.map(Student.fromMap).toList();
  }

  Future<List<int>> participantStudentIds(int periodId) async {
    final db = AppDatabase.instance.db;
    final rows = await db.query(
      'period_participants',
      columns: ['student_id'],
      where: 'period_id = ?',
      whereArgs: [periodId],
    );
    return rows.map((r) => r['student_id'] as int).toList();
  }

  /// Activate the period, insert confirmed participants, and generate NOT_PAID payment rows.
  Future<void> openPeriod({
    required int periodId,
    required List<int> confirmedStudentIds,
    required double amountDue,
    int? adminId,
  }) async {
    final db = AppDatabase.instance.db;

    final pRows = await db.query('accommodation_periods',
        where: 'id = ?', whereArgs: [periodId], limit: 1);
    if (pRows.isEmpty) throw Exception('Period not found');
    final period = AccommodationPeriod.fromMap(pRows.first);
    if (!period.isDraft) {
      throw Exception('Only DRAFT periods can be opened.');
    }

    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.update(
        'accommodation_periods',
        {'status': 'ACTIVE'},
        where: 'id = ?',
        whereArgs: [periodId],
      );

      for (final sid in confirmedStudentIds) {
        await txn.insert(
          'period_participants',
          {
            'period_id': periodId,
            'student_id': sid,
            'confirmed': 1,
            'created_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );

        await txn.insert('payments', {
          'student_id': sid,
          'category': 'THREE_MONTH_FIXED',
          'period_id': periodId,
          'period_label': period.name,
          'amount_due': amountDue,
          'amount_paid': 0,
          'status': 'NOT_PAID',
          'recorded_by': adminId,
          'created_at': now,
          'updated_at': now,
        });
      }
    });
  }

  Future<void> closePeriod(int periodId) async {
    final db = AppDatabase.instance.db;
    await db.update(
      'accommodation_periods',
      {'status': 'CLOSED'},
      where: 'id = ?',
      whereArgs: [periodId],
    );
  }
}
