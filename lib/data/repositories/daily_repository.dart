import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../data/database/app_database.dart';
import '../models/daily_stay.dart';

class DailyRepository {
  Future<List<DailyStayView>> list() async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT d.id, d.student_id, d.room_id, d.arrival_date, d.departure_date,
             d.daily_rate, d.billable_days, d.total_amount, d.amount_paid,
             d.created_at,
             s.student_id AS student_code, s.full_name AS student_name,
             r.room_number, h.name AS house_name
      FROM daily_stays d
      JOIN students s ON s.id = d.student_id
      JOIN rooms r ON r.id = d.room_id
      JOIN houses h ON h.id = r.house_id
      ORDER BY d.created_at DESC
    ''');
    return rows.map((m) => DailyStayView(
          stay: DailyStay.fromMap(m),
          studentCode: m['student_code'] as String,
          studentName: m['student_name'] as String,
          roomNumber: m['room_number'] as String,
          houseName: m['house_name'] as String,
        )).toList();
  }

  /// Billable days: inclusive of arrival and departure days.
  /// Configurable later; default = (departure - arrival).inDays + 1
  int billableDays(DateTime arrival, DateTime departure) {
    final a = DateTime(arrival.year, arrival.month, arrival.day);
    final d = DateTime(departure.year, departure.month, departure.day);
    final diff = d.difference(a).inDays + 1;
    return diff < 1 ? 0 : diff;
  }

  Future<int> createStay({
    required int studentId,
    required int roomId,
    required DateTime arrival,
    required DateTime departure,
    required double dailyRate,
    required double amountPaid,
  }) async {
    final db = AppDatabase.instance.db;
    final days = billableDays(arrival, departure);
    final total = days * dailyRate;
    final now = DateTime.now().toIso8601String();

    return db.transaction((txn) async {
      final stayId = await txn.insert('daily_stays', {
        'student_id': studentId,
        'room_id': roomId,
        'arrival_date': arrival.toIso8601String().split('T').first,
        'departure_date': departure.toIso8601String().split('T').first,
        'daily_rate': dailyRate,
        'billable_days': days,
        'total_amount': total,
        'amount_paid': amountPaid,
        'created_at': now,
      });

      final status = amountPaid >= total && total > 0
          ? 'PAID'
          : amountPaid > 0
              ? 'PARTIALLY_PAID'
              : 'NOT_PAID';

      await txn.insert('payments', {
        'student_id': studentId,
        'category': 'DAILY_ACCOMMODATION',
        'daily_stay_id': stayId,
        'period_label':
            '${arrival.toIso8601String().split('T').first} to ${departure.toIso8601String().split('T').first}',
        'amount_due': total,
        'amount_paid': amountPaid,
        'payment_date':
            amountPaid > 0 ? DateTime.now().toIso8601String() : null,
        'status': status,
        'created_at': now,
        'updated_at': now,
      });

      return stayId;
    });
  }
}
