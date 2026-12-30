import '../../data/database/app_database.dart';

class DashboardStats {
  final int totalStudents;
  final int totalHouses;
  final int totalRooms;
  final int totalBeds;
  final int occupiedBeds;
  final int fullyOccupiedRooms;
  final int paidCount;
  final int notPaidCount;
  final int partiallyPaidCount;
  final String? activePeriodName;
  final String? activePeriodStart;
  final String? activePeriodEnd;

  const DashboardStats({
    required this.totalStudents,
    required this.totalHouses,
    required this.totalRooms,
    required this.totalBeds,
    required this.occupiedBeds,
    required this.fullyOccupiedRooms,
    required this.paidCount,
    required this.notPaidCount,
    required this.partiallyPaidCount,
    this.activePeriodName,
    this.activePeriodStart,
    this.activePeriodEnd,
  });

  int get availableBeds => totalBeds - occupiedBeds;
}

class UnpaidStudentRow {
  final int paymentId;
  final int studentId;
  final String studentCode;
  final String studentName;
  final String? houseName;
  final String? roomNumber;
  final String category;
  final String periodLabel;
  final double amountDue;
  final double amountPaid;
  final double outstanding;
  final String status;

  const UnpaidStudentRow({
    required this.paymentId,
    required this.studentId,
    required this.studentCode,
    required this.studentName,
    this.houseName,
    this.roomNumber,
    required this.category,
    required this.periodLabel,
    required this.amountDue,
    required this.amountPaid,
    required this.outstanding,
    required this.status,
  });
}

class ActivityRow {
  final String action;
  final String? details;
  final String createdAt;
  const ActivityRow({required this.action, this.details, required this.createdAt});
}

class DashboardRepository {
  /// Single combined query for all KPI counters. ~1 round-trip.
  Future<DashboardStats> stats() async {
    final db = AppDatabase.instance.db;

    final rows = await db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM students WHERE is_active = 1) AS total_students,
        (SELECT COUNT(*) FROM houses) AS total_houses,
        (SELECT COUNT(*) FROM rooms) AS total_rooms,
        (SELECT COALESCE(SUM(max_occupants),0) FROM rooms) AS total_beds,
        (SELECT COUNT(*) FROM room_allocations WHERE ended_at IS NULL) AS occupied_beds,
        (SELECT COUNT(*) FROM rooms r
          WHERE r.max_occupants > 0
            AND (SELECT COUNT(*) FROM room_allocations a
                 WHERE a.room_id = r.id AND a.ended_at IS NULL) >= r.max_occupants) AS full_rooms,
        (SELECT COUNT(*) FROM payments WHERE status = 'PAID') AS paid,
        (SELECT COUNT(*) FROM payments WHERE status = 'NOT_PAID') AS not_paid,
        (SELECT COUNT(*) FROM payments WHERE status = 'PARTIALLY_PAID') AS partial,
        (SELECT name FROM accommodation_periods WHERE status = 'ACTIVE'
          ORDER BY start_date DESC LIMIT 1) AS period_name,
        (SELECT start_date FROM accommodation_periods WHERE status = 'ACTIVE'
          ORDER BY start_date DESC LIMIT 1) AS period_start,
        (SELECT end_date FROM accommodation_periods WHERE status = 'ACTIVE'
          ORDER BY start_date DESC LIMIT 1) AS period_end
    ''');
    final m = rows.first;
    return DashboardStats(
      totalStudents: (m['total_students'] as int?) ?? 0,
      totalHouses: (m['total_houses'] as int?) ?? 0,
      totalRooms: (m['total_rooms'] as int?) ?? 0,
      totalBeds: (m['total_beds'] as int?) ?? 0,
      occupiedBeds: (m['occupied_beds'] as int?) ?? 0,
      fullyOccupiedRooms: (m['full_rooms'] as int?) ?? 0,
      paidCount: (m['paid'] as int?) ?? 0,
      notPaidCount: (m['not_paid'] as int?) ?? 0,
      partiallyPaidCount: (m['partial'] as int?) ?? 0,
      activePeriodName: m['period_name'] as String?,
      activePeriodStart: m['period_start'] as String?,
      activePeriodEnd: m['period_end'] as String?,
    );
  }

  /// Limited unpaid rows (default 200) — enough for the dashboard view.
  Future<List<UnpaidStudentRow>> unpaidStudents({int limit = 200}) async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT p.id AS payment_id, p.student_id, p.category, p.period_label,
             p.amount_due, p.amount_paid, p.status,
             s.student_id AS student_code, s.full_name AS student_name,
             h.name AS house_name, r.room_number
      FROM payments p
      JOIN students s ON s.id = p.student_id
      LEFT JOIN room_allocations a
             ON a.student_id = p.student_id AND a.ended_at IS NULL
      LEFT JOIN rooms r ON r.id = a.room_id
      LEFT JOIN houses h ON h.id = r.house_id
      WHERE p.status != 'PAID'
      ORDER BY p.status DESC, p.amount_due DESC
      LIMIT ?
    ''', [limit]);
    return rows.map((m) {
      final due = (m['amount_due'] as num).toDouble();
      final paid = (m['amount_paid'] as num).toDouble();
      return UnpaidStudentRow(
        paymentId: m['payment_id'] as int,
        studentId: m['student_id'] as int,
        studentCode: m['student_code'] as String,
        studentName: m['student_name'] as String,
        houseName: m['house_name'] as String?,
        roomNumber: m['room_number'] as String?,
        category: m['category'] as String,
        periodLabel: (m['period_label'] as String?) ?? '—',
        amountDue: due,
        amountPaid: paid,
        outstanding: due - paid,
        status: m['status'] as String,
      );
    }).toList();
  }

  Future<List<ActivityRow>> recentActivity({int limit = 10}) async {
    final db = AppDatabase.instance.db;
    final rows = await db.query('activity_logs',
        orderBy: 'id DESC', limit: limit);
    return rows
        .map((m) => ActivityRow(
              action: m['action'] as String,
              details: m['details'] as String?,
              createdAt: m['created_at'] as String,
            ))
        .toList();
  }
}
