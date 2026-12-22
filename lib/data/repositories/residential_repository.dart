import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../data/database/app_database.dart';
import '../models/residential.dart';

class ResidentialRepository {
  Future<List<ResidentialPeriod>> listPeriods() async {
    final db = AppDatabase.instance.db;
    final rows = await db.query('residential_periods',
        orderBy: 'start_date DESC');
    return rows.map(ResidentialPeriod.fromMap).toList();
  }

  Future<int> createPeriod(String name, String start, String end) async {
    final db = AppDatabase.instance.db;
    return db.insert('residential_periods', {
      'name': name.trim(),
      'start_date': start,
      'end_date': end,
      'status': 'DRAFT',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> setPeriodStatus(int id, String status) async {
    final db = AppDatabase.instance.db;
    await db.update('residential_periods', {'status': status},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<List<ResidentialParticipantView>> participants(int periodId) async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT rp.id AS participant_id, rp.student_id, rp.fee_due,
             s.student_id AS student_code, s.full_name AS student_name,
             s.category,
             p.id AS payment_id, p.amount_paid, p.status AS payment_status
      FROM residential_participants rp
      JOIN students s ON s.id = rp.student_id
      LEFT JOIN payments p
             ON p.student_id = rp.student_id
            AND p.residential_id = rp.residential_period_id
            AND p.category = 'RESIDENTIAL_MONTHLY'
      WHERE rp.residential_period_id = ?
      ORDER BY s.full_name COLLATE NOCASE
    ''', [periodId]);
    return rows.map((m) {
      return ResidentialParticipantView(
        participantId: m['participant_id'] as int,
        studentId: m['student_id'] as int,
        studentCode: m['student_code'] as String,
        studentName: m['student_name'] as String,
        category: m['category'] as String,
        feeDue: (m['fee_due'] as num).toDouble(),
        paymentId: m['payment_id'] as int?,
        amountPaid: (m['amount_paid'] as num?)?.toDouble() ?? 0,
        paymentStatus: m['payment_status'] as String?,
      );
    }).toList();
  }

  /// Add a participant and create a NOT_PAID payment row.
  Future<void> addParticipant({
    required int periodId,
    required int studentId,
    required double feeDue,
  }) async {
    final db = AppDatabase.instance.db;
    final pRows = await db.query('residential_periods',
        where: 'id = ?', whereArgs: [periodId], limit: 1);
    if (pRows.isEmpty) throw Exception('Residential period not found');
    final period = ResidentialPeriod.fromMap(pRows.first);
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      await txn.insert(
        'residential_participants',
        {
          'residential_period_id': periodId,
          'student_id': studentId,
          'fee_due': feeDue,
          'created_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );

      final existingPayment = await txn.query(
        'payments',
        columns: ['id'],
        where:
            "student_id = ? AND residential_id = ? AND category = 'RESIDENTIAL_MONTHLY'",
        whereArgs: [studentId, periodId],
        limit: 1,
      );

      if (existingPayment.isEmpty) {
        await txn.insert('payments', {
          'student_id': studentId,
          'category': 'RESIDENTIAL_MONTHLY',
          'residential_id': periodId,
          'period_label': period.name,
          'amount_due': feeDue,
          'amount_paid': 0,
          'status': 'NOT_PAID',
          'created_at': now,
          'updated_at': now,
        });
      }
    });
  }

  Future<void> removeParticipant(int participantId) async {
    final db = AppDatabase.instance.db;
    await db.delete('residential_participants',
        where: 'id = ?', whereArgs: [participantId]);
  }
}
