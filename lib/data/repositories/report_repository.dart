import '../../data/database/app_database.dart';
import '../../services/report_service.dart';

class ReportRepository {
  Future<ReportTable> studentAccommodationList() async {
    final rows = await AppDatabase.instance.db.rawQuery('''
      SELECT s.student_id, s.full_name, s.category, s.accommodation_status,
             h.name AS house_name, r.room_number
      FROM students s
      LEFT JOIN room_allocations a ON a.student_id = s.id AND a.ended_at IS NULL
      LEFT JOIN rooms r ON r.id = a.room_id
      LEFT JOIN houses h ON h.id = r.house_id
      WHERE s.is_active = 1
      ORDER BY s.full_name COLLATE NOCASE
    ''');
    return ReportTable(
      title: 'Student Accommodation List',
      headers: [
        'Student ID',
        'Full Name',
        'Category',
        'Accommodation',
        'House',
        'Room'
      ],
      rows: rows
          .map((m) => [
                '${m['student_id']}',
                '${m['full_name']}',
                '${m['category']}',
                '${m['accommodation_status']}',
                '${m['house_name'] ?? '—'}',
                '${m['room_number'] ?? '—'}',
              ])
          .toList(),
    );
  }

  Future<ReportTable> houseOccupancy() async {
    final rows = await AppDatabase.instance.db.rawQuery('''
      SELECT h.name,
             COUNT(DISTINCT r.id) AS rooms,
             COALESCE(SUM(r.max_occupants),0) AS beds,
             (SELECT COUNT(*) FROM room_allocations a
                JOIN rooms r2 ON r2.id = a.room_id
               WHERE r2.house_id = h.id AND a.ended_at IS NULL) AS occupied
      FROM houses h
      LEFT JOIN rooms r ON r.house_id = h.id
      GROUP BY h.id
      ORDER BY h.name COLLATE NOCASE
    ''');
    return ReportTable(
      title: 'House Occupancy Report',
      headers: ['House', 'Rooms', 'Total Beds', 'Occupied', 'Available'],
      rows: rows
          .map((m) => [
                '${m['name']}',
                '${m['rooms']}',
                '${m['beds']}',
                '${m['occupied']}',
                '${(m['beds'] as int) - (m['occupied'] as int)}',
              ])
          .toList(),
    );
  }

  Future<ReportTable> roomOccupancy() async {
    final rows = await AppDatabase.instance.db.rawQuery('''
      SELECT h.name AS house_name, r.room_number, r.max_occupants,
             (SELECT COUNT(*) FROM room_allocations a
                WHERE a.room_id = r.id AND a.ended_at IS NULL) AS occupied
      FROM rooms r
      JOIN houses h ON h.id = r.house_id
      ORDER BY h.name COLLATE NOCASE, r.room_number COLLATE NOCASE
    ''');
    return ReportTable(
      title: 'Room Occupancy Report',
      headers: ['House', 'Room', 'Max', 'Occupied', 'Available', 'Status'],
      rows: rows.map((m) {
        final max = m['max_occupants'] as int;
        final occ = m['occupied'] as int;
        return [
          '${m['house_name']}',
          '${m['room_number']}',
          '$max',
          '$occ',
          '${max - occ}',
          occ >= max ? 'FULL' : '$occ/$max',
        ];
      }).toList(),
    );
  }

  Future<ReportTable> unpaidStudents() async {
    final rows = await AppDatabase.instance.db.rawQuery('''
      SELECT s.student_id, s.full_name, p.category, p.period_label,
             p.amount_due, p.amount_paid, p.status
      FROM payments p
      JOIN students s ON s.id = p.student_id
      WHERE p.status != 'PAID'
      ORDER BY p.status, s.full_name
    ''');
    return ReportTable(
      title: 'Unpaid Students Report',
      headers: [
        'Student ID',
        'Full Name',
        'Category',
        'Period',
        'Due',
        'Paid',
        'Outstanding',
        'Status'
      ],
      rows: rows
          .map((m) => [
                '${m['student_id']}',
                '${m['full_name']}',
                '${m['category']}',
                '${m['period_label'] ?? '—'}',
                '${(m['amount_due'] as num).toStringAsFixed(2)}',
                '${(m['amount_paid'] as num).toStringAsFixed(2)}',
                '${((m['amount_due'] as num) - (m['amount_paid'] as num)).toStringAsFixed(2)}',
                '${m['status']}',
              ])
          .toList(),
    );
  }

  Future<ReportTable> paymentsByCategory(String category) async {
    final rows = await AppDatabase.instance.db.rawQuery('''
      SELECT s.student_id, s.full_name, p.period_label, p.amount_due,
             p.amount_paid, p.status, p.payment_date, p.payment_method
      FROM payments p
      JOIN students s ON s.id = p.student_id
      WHERE p.category = ?
      ORDER BY p.created_at DESC
    ''', [category]);
    return ReportTable(
      title: '$category Payment Report',
      headers: [
        'Student ID',
        'Full Name',
        'Period',
        'Due',
        'Paid',
        'Status',
        'Date',
        'Method'
      ],
      rows: rows
          .map((m) => [
                '${m['student_id']}',
                '${m['full_name']}',
                '${m['period_label'] ?? '—'}',
                '${(m['amount_due'] as num).toStringAsFixed(2)}',
                '${(m['amount_paid'] as num).toStringAsFixed(2)}',
                '${m['status']}',
                '${m['payment_date'] ?? '—'}',
                '${m['payment_method'] ?? '—'}',
              ])
          .toList(),
    );
  }

  Future<ReportTable> outstandingBalances() async {
    final rows = await AppDatabase.instance.db.rawQuery('''
      SELECT s.student_id, s.full_name,
             SUM(p.amount_due - p.amount_paid) AS outstanding
      FROM payments p
      JOIN students s ON s.id = p.student_id
      WHERE p.amount_paid < p.amount_due
      GROUP BY s.id
      ORDER BY outstanding DESC
    ''');
    return ReportTable(
      title: 'Outstanding Balance Report',
      headers: ['Student ID', 'Full Name', 'Outstanding'],
      rows: rows
          .map((m) => [
                '${m['student_id']}',
                '${m['full_name']}',
                '${(m['outstanding'] as num).toStringAsFixed(2)}',
              ])
          .toList(),
    );
  }
}
