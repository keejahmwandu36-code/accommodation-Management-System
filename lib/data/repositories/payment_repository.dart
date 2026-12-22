import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../data/database/app_database.dart';
import '../models/payment.dart';

class PaymentFilter {
  final String? category;
  final String? status;
  final int? periodId;
  final String? query;
  final int? houseId;

  const PaymentFilter({
    this.category,
    this.status,
    this.periodId,
    this.query,
    this.houseId,
  });

  PaymentFilter copyWith({
    String? category,
    bool clearCategory = false,
    String? status,
    bool clearStatus = false,
    int? periodId,
    bool clearPeriod = false,
    String? query,
    int? houseId,
    bool clearHouse = false,
  }) =>
      PaymentFilter(
        category: clearCategory ? null : (category ?? this.category),
        status: clearStatus ? null : (status ?? this.status),
        periodId: clearPeriod ? null : (periodId ?? this.periodId),
        query: query ?? this.query,
        houseId: clearHouse ? null : (houseId ?? this.houseId),
      );
}

class PaymentRepository {
  Future<List<PaymentView>> list(PaymentFilter f) async {
    final db = AppDatabase.instance.db;
    final where = <String>[];
    final args = <Object?>[];

    if (f.category != null) {
      where.add('p.category = ?');
      args.add(f.category);
    }
    if (f.status != null) {
      where.add('p.status = ?');
      args.add(f.status);
    }
    if (f.periodId != null) {
      where.add('p.period_id = ?');
      args.add(f.periodId);
    }
    if (f.query != null && f.query!.trim().isNotEmpty) {
      where.add('(s.student_id LIKE ? OR s.full_name LIKE ?)');
      final q = '%${f.query!.trim()}%';
      args.add(q);
      args.add(q);
    }
    if (f.houseId != null) {
      where.add(
          'EXISTS (SELECT 1 FROM room_allocations a JOIN rooms r ON r.id=a.room_id WHERE a.student_id=p.student_id AND a.ended_at IS NULL AND r.house_id=?)');
      args.add(f.houseId);
    }

    final rows = await db.rawQuery('''
      SELECT p.id, p.student_id, p.category, p.period_id, p.residential_id,
             p.daily_stay_id, p.period_label, p.amount_due, p.amount_paid,
             p.payment_date, p.payment_method, p.status,
             p.created_at, p.updated_at,
             s.student_id AS student_code, s.full_name AS student_name,
             h.name AS house_name, r.room_number
      FROM payments p
      JOIN students s ON s.id = p.student_id
      LEFT JOIN room_allocations a
             ON a.student_id = p.student_id AND a.ended_at IS NULL
      LEFT JOIN rooms r ON r.id = a.room_id
      LEFT JOIN houses h ON h.id = r.house_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY p.created_at DESC, p.id DESC
    ''', args);

    return rows.map((m) => PaymentView(
          payment: Payment.fromMap(m),
          studentCode: m['student_code'] as String,
          studentName: m['student_name'] as String,
          houseName: m['house_name'] as String?,
          roomNumber: m['room_number'] as String?,
        )).toList();
  }

  Future<void> recordPayment({
    required int paymentId,
    required double amountPaid,
    String? paymentDate,
    String? method,
  }) async {
    final db = AppDatabase.instance.db;
    final rows = await db
        .query('payments', where: 'id = ?', whereArgs: [paymentId], limit: 1);
    if (rows.isEmpty) throw Exception('Payment not found');
    final due = (rows.first['amount_due'] as num).toDouble();
    final status = amountPaid >= due && due > 0
        ? 'PAID'
        : amountPaid > 0
            ? 'PARTIALLY_PAID'
            : 'NOT_PAID';
    await db.update(
      'payments',
      {
        'amount_paid': amountPaid,
        'payment_date': paymentDate ?? DateTime.now().toIso8601String(),
        'payment_method': method,
        'status': status,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [paymentId],
    );
  }
}
