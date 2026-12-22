import '../../data/database/app_database.dart';
import '../models/student.dart';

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
  const ActivityRow(
      {required this.action, this.details, required this.createdAt});
}

class DashboardRepository {
  Future<DashboardStats> stats() async {
    final db = AppDatabase.instance.db;

    final totalStudents = await _count('SELECT COUNT(*) AS c FROM students WHERE is_active = 1');
    final totalHouses = await _count('SELECT COUNT(*) AS c FROM houses');
    final totalRooms = await _count('SELECT COUNT(*) AS c FROM rooms');
    final totalBeds = await _sum('SELECT COALESCE(SUM(max_occupants),0) AS s FROM rooms');
    final occupiedBeds = await _count(
        'SELECT COUNT(*) AS c FROM room_allocations WHERE ended_at IS NULL');
    final fullyOccupiedRooms = await _count('''
      SELECT COUNT(*) AS c FROM rooms r
      WHERE (SELECT COUNT(*) FROM room_allocations a
              WHERE a.room_id = r.id AND a.ended_at IS NULL) >= r.max_occupants
        AND r.max_occupants > 0
    ''');

    final paid = await _count(
        "SELECT COUNT(*) AS c FROM payments WHERE status = 'PAID'");
    final notPaid = await _count(
        "SELECT COUNT(*) AS c FROM payments WHERE status = 'NOT_PAID'");
    final partial = await _count(
        "SELECT COUNT(*) AS c FROM payments WHERE status = 'PARTIALLY_PAID'");

    final periodRows = await db.query('accommodation_periods',
        where: "status = 'ACTIVE'", orderBy: 'start_date DESC', limit: 1);
    String? pName, pStart, pEnd;
    if (periodRows.isNotEmpty) {
      pName = periodRows.first['name'] as String?;
      pStart = periodRows.first['start_date'] as String?;
      pEnd = periodRows.first['end_date'] as String?;
    }

    return DashboardStats(
      totalStudents: totalStudents,
      totalHouses: totalHouses,
      totalRooms: totalRooms,
      totalBeds: totalBeds,
      occupiedBeds: occupiedBeds,
      fullyOccupiedRooms: fullyOccupiedRooms,
      paidCount: paid,
      notPaidCount: notPaid,
      partiallyPaidCount: partial,
      activePeriodName: pName,
      activePeriodStart: pStart,
      activePeriodEnd: pEnd,
    );
  }

  Future<int> _count(String sql) async {
    final r = await AppDatabase.instance.db.rawQuery(sql);
    return (r.first['c'] as int?) ?? 0;
  }

  Future<int> _sum(String sql) async {
    final r = await AppDatabase.instance.db.rawQuery(sql);
    return (r.first['s'] as int?) ?? 0;
  }

  Future<List<UnpaidStudentRow>> unpaidStudents() async {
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
    ''');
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
        orderBy: 'created_at DESC', limit: limit);
    return rows
        .map((m) => ActivityRow(
              action: m['action'] as String,
              details: m['details'] as String?,
              createdAt: m['created_at'] as String,
            ))
        .toList();
  }
}
