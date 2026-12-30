import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../data/database/app_database.dart';
import '../models/accommodation_period.dart';
import '../models/student.dart';

class SeasonTotals {
  final int expected;
  final int paid;
  final int partiallyPaid;
  final int notPaid;
  final double totalDue;
  final double totalPaid;
  final double totalOutstanding;

  const SeasonTotals({
    required this.expected,
    required this.paid,
    required this.partiallyPaid,
    required this.notPaid,
    required this.totalDue,
    required this.totalPaid,
    required this.totalOutstanding,
  });

  double get completionPct =>
      totalDue <= 0 ? 0 : (totalPaid / totalDue) * 100;
}

class SeasonPaymentRow {
  final int paymentId;
  final int studentId;
  final String studentCode;
  final String studentName;
  final String? houseName;
  final String? roomNumber;
  final double amountDue;
  final double amountPaid;
  final double outstanding;
  final String status;
  final String? paymentDate;
  final String? paymentMethod;

  const SeasonPaymentRow({
    required this.paymentId,
    required this.studentId,
    required this.studentCode,
    required this.studentName,
    this.houseName,
    this.roomNumber,
    required this.amountDue,
    required this.amountPaid,
    required this.outstanding,
    required this.status,
    this.paymentDate,
    this.paymentMethod,
  });
}

class PeriodRepository {
  Future<List<AccommodationPeriod>> list() async {
    final db = AppDatabase.instance.db;
    final rows = await db.query('accommodation_periods',
        orderBy: 'start_date DESC');
    return rows.map(AccommodationPeriod.fromMap).toList();
  }

  Future<AccommodationPeriod?> getById(int id) async {
    final db = AppDatabase.instance.db;
    final rows = await db.query('accommodation_periods',
        where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AccommodationPeriod.fromMap(rows.first);
  }

  Future<AccommodationPeriod?> active() async {
    final db = AppDatabase.instance.db;
    final rows = await db.query('accommodation_periods',
        where: "status = 'ACTIVE'", orderBy: 'start_date DESC', limit: 1);
    return rows.isEmpty ? null : AccommodationPeriod.fromMap(rows.first);
  }

  Future<List<Student>> accommodatedFullTimeStudents() async {
    final db = AppDatabase.instance.db;
    final rows = await db.query(
      'students',
      where:
          "category = 'FULL_TIME' AND is_active = 1 AND accommodation_status = 'ACCOMMODATED'",
      orderBy: 'full_name COLLATE NOCASE',
    );
    return rows.map(Student.fromMap).toList();
  }

  Future<int> create(String name, String startDate, String endDate) async {
    final db = AppDatabase.instance.db;
    final overlap = await db.rawQuery('''
      SELECT COUNT(*) AS c FROM accommodation_periods
      WHERE status != 'CLOSED'
        AND NOT (end_date < ? OR start_date > ?)
    ''', [startDate, endDate]);
    if (((overlap.first['c'] as int?) ?? 0) > 0) {
      throw Exception(
          'A DRAFT or ACTIVE season already overlaps with $startDate..$endDate.');
    }
    return db.insert('accommodation_periods', {
      'name': name.trim(),
      'start_date': startDate,
      'end_date': endDate,
      'status': 'DRAFT',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> openPeriod({
    required int periodId,
    required List<int> confirmedStudentIds,
    required double amountDue,
    int? adminId,
  }) async {
    final db = AppDatabase.instance.db;
    final pRows = await db.query('accommodation_periods',
        where: 'id = ?', whereArgs: [periodId], limit: 1);
    if (pRows.isEmpty) throw Exception('Season not found');
    final period = AccommodationPeriod.fromMap(pRows.first);
    if (!period.isDraft) throw Exception('Only DRAFT seasons can be opened.');

    final activeCount = await db.rawQuery(
        "SELECT COUNT(*) AS c FROM accommodation_periods WHERE status = 'ACTIVE'");
    if (((activeCount.first['c'] as int?) ?? 0) > 0) {
      throw Exception(
          'Another season is already ACTIVE. Close it first before opening a new one.');
    }

    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update('accommodation_periods', {'status': 'ACTIVE'},
          where: 'id = ?', whereArgs: [periodId]);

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
    final p = await getById(periodId);
    if (p == null) throw Exception('Season not found');
    if (!p.isActive) throw Exception('Only ACTIVE seasons can be closed.');
    await db.update(
      'accommodation_periods',
      {
        'status': 'CLOSED',
        'closed_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [periodId],
    );
  }

  Future<SeasonTotals> totalsForSeason(int periodId) async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT
        COUNT(*) AS expected,
        SUM(CASE WHEN status = 'PAID' THEN 1 ELSE 0 END) AS paid,
        SUM(CASE WHEN status = 'PARTIALLY_PAID' THEN 1 ELSE 0 END) AS partial,
        SUM(CASE WHEN status = 'NOT_PAID' THEN 1 ELSE 0 END) AS not_paid,
        COALESCE(SUM(amount_due), 0) AS total_due,
        COALESCE(SUM(amount_paid), 0) AS total_paid
      FROM payments
      WHERE category = 'THREE_MONTH_FIXED' AND period_id = ?
    ''', [periodId]);
    final m = rows.first;
    final due = (m['total_due'] as num).toDouble();
    final paid = (m['total_paid'] as num).toDouble();
    return SeasonTotals(
      expected: (m['expected'] as int?) ?? 0,
      paid: (m['paid'] as int?) ?? 0,
      partiallyPaid: (m['partial'] as int?) ?? 0,
      notPaid: (m['not_paid'] as int?) ?? 0,
      totalDue: due,
      totalPaid: paid,
      totalOutstanding: due - paid,
    );
  }

  Future<List<SeasonPaymentRow>> historyForSeason(int periodId) async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT p.id AS payment_id, p.student_id,
             p.amount_due, p.amount_paid, p.status,
             p.payment_date, p.payment_method,
             s.student_id AS student_code, s.full_name AS student_name,
             h.name AS house_name, r.room_number
      FROM payments p
      JOIN students s ON s.id = p.student_id
      LEFT JOIN room_allocations a
             ON a.student_id = p.student_id AND a.ended_at IS NULL
      LEFT JOIN rooms r ON r.id = a.room_id
      LEFT JOIN houses h ON h.id = r.house_id
      WHERE p.category = 'THREE_MONTH_FIXED' AND p.period_id = ?
      ORDER BY p.status, s.full_name COLLATE NOCASE
    ''', [periodId]);
    return rows.map((m) {
      final due = (m['amount_due'] as num).toDouble();
      final paid = (m['amount_paid'] as num).toDouble();
      return SeasonPaymentRow(
        paymentId: m['payment_id'] as int,
        studentId: m['student_id'] as int,
        studentCode: m['student_code'] as String,
        studentName: m['student_name'] as String,
        houseName: m['house_name'] as String?,
        roomNumber: m['room_number'] as String?,
        amountDue: due,
        amountPaid: paid,
        outstanding: due - paid,
        status: m['status'] as String,
        paymentDate: m['payment_date'] as String?,
        paymentMethod: m['payment_method'] as String?,
      );
    }).toList();
  }
}
