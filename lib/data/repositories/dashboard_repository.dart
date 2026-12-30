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
  const ActivityRow(
      {required this.action, this.details, required this.createdAt});
}

/// House row with gender + room/bed occupancy.
class HouseOverview {
  final int id;
  final String name;
  final String? gender;
  final int roomCount;
  final int totalBeds;
  final int occupiedBeds;

  const HouseOverview({
    required this.id,
    required this.name,
    this.gender,
    required this.roomCount,
    required this.totalBeds,
    required this.occupiedBeds,
  });

  int get available => totalBeds - occupiedBeds;
  double get fillRatio => totalBeds == 0 ? 0 : occupiedBeds / totalBeds;
}

/// Rooms near or at capacity for alerts.
class RoomAlert {
  final int roomId;
  final String houseName;
  final String roomNumber;
  final int occupied;
  final int maxOccupants;
  final String status; // FULL | NEAR

  const RoomAlert({
    required this.roomId,
    required this.houseName,
    required this.roomNumber,
    required this.occupied,
    required this.maxOccupants,
    required this.status,
  });
}

/// Payment trend per season for the chart.
class SeasonTrend {
  final String name;
  final double totalDue;
  final double totalPaid;
  const SeasonTrend(
      {required this.name, required this.totalDue, required this.totalPaid});
  double get completionPct =>
      totalDue <= 0 ? 0 : (totalPaid / totalDue) * 100;
}

class DashboardRepository {
  /// Single combined query for all counters.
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

  /// All houses with gender + rooms + bed occupancy.
  Future<List<HouseOverview>> housesOverview() async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT h.id, h.name, h.gender,
             (SELECT COUNT(*) FROM rooms r WHERE r.house_id = h.id) AS room_count,
             (SELECT COALESCE(SUM(r.max_occupants),0) FROM rooms r
                WHERE r.house_id = h.id) AS total_beds,
             (SELECT COUNT(*) FROM room_allocations a
                JOIN rooms r ON r.id = a.room_id
               WHERE r.house_id = h.id AND a.ended_at IS NULL) AS occupied_beds
      FROM houses h
      ORDER BY h.name COLLATE NOCASE
    ''');
    return rows.map((m) {
      return HouseOverview(
        id: m['id'] as int,
        name: m['name'] as String,
        gender: m['gender'] as String?,
        roomCount: (m['room_count'] as int?) ?? 0,
        totalBeds: (m['total_beds'] as int?) ?? 0,
        occupiedBeds: (m['occupied_beds'] as int?) ?? 0,
      );
    }).toList();
  }

  /// Rooms that are full or near capacity (>= 80%).
  Future<List<RoomAlert>> roomAlerts({int limit = 12}) async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT r.id AS room_id, r.room_number, r.max_occupants,
             h.name AS house_name,
             (SELECT COUNT(*) FROM room_allocations a
                WHERE a.room_id = r.id AND a.ended_at IS NULL) AS occupied
      FROM rooms r JOIN houses h ON h.id = r.house_id
      WHERE r.max_occupants > 0
        AND (SELECT COUNT(*) FROM room_allocations a
              WHERE a.room_id = r.id AND a.ended_at IS NULL) * 10 >= r.max_occupants * 8
      ORDER BY (CAST(occupied AS REAL) / r.max_occupants) DESC
      LIMIT ?
    ''', [limit]);
    return rows.map((m) {
      final maxO = m['max_occupants'] as int;
      final occ = m['occupied'] as int;
      return RoomAlert(
        roomId: m['room_id'] as int,
        houseName: m['house_name'] as String,
        roomNumber: m['room_number'] as String,
        occupied: occ,
        maxOccupants: maxO,
        status: occ >= maxO ? 'FULL' : 'NEAR',
      );
    }).toList();
  }

  /// Payment trend per accommodation season (last 6 by start date).
  Future<List<SeasonTrend>> paymentTrends({int limit = 6}) async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT p.name, p.start_date,
             COALESCE(SUM(CASE WHEN pay.category='THREE_MONTH_FIXED' THEN pay.amount_due END),0) AS total_due,
             COALESCE(SUM(CASE WHEN pay.category='THREE_MONTH_FIXED' THEN pay.amount_paid END),0) AS total_paid
      FROM accommodation_periods p
      LEFT JOIN payments pay ON pay.period_id = p.id
      GROUP BY p.id
      ORDER BY p.start_date DESC
      LIMIT ?
    ''', [limit]);
    final list = rows.map((m) {
      return SeasonTrend(
        name: m['name'] as String,
        totalDue: (m['total_due'] as num).toDouble(),
        totalPaid: (m['total_paid'] as num).toDouble(),
      );
    }).toList();
    return list.reversed.toList(); // oldest → newest for chart
  }
}
