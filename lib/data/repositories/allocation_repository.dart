import '../../data/database/app_database.dart';
import '../models/room_allocation.dart';

class RoomFullException implements Exception {
  final String message;
  RoomFullException(this.message);
  @override
  String toString() => message;
}

class GenderMismatchException implements Exception {
  final String message;
  GenderMismatchException(this.message);
  @override
  String toString() => message;
}

class AllocationRepository {
  Future<List<AllocationView>> listActive() async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT a.id, a.student_id, a.room_id, a.allocated_at,
             a.ended_at, a.ended_reason,
             s.student_id AS student_code, s.full_name AS student_name,
             r.room_number, h.name AS house_name, h.id AS house_id
      FROM room_allocations a
      JOIN students s ON s.id = a.student_id
      JOIN rooms r ON r.id = a.room_id
      JOIN houses h ON h.id = r.house_id
      WHERE a.ended_at IS NULL
      ORDER BY h.name COLLATE NOCASE, r.room_number COLLATE NOCASE
    ''');
    return rows.map(_view).toList();
  }

  Future<List<AllocationView>> listHistory({int limit = 100}) async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT a.id, a.student_id, a.room_id, a.allocated_at,
             a.ended_at, a.ended_reason,
             s.student_id AS student_code, s.full_name AS student_name,
             r.room_number, h.name AS house_name, h.id AS house_id
      FROM room_allocations a
      JOIN students s ON s.id = a.student_id
      JOIN rooms r ON r.id = a.room_id
      JOIN houses h ON h.id = r.house_id
      WHERE a.ended_at IS NOT NULL
      ORDER BY a.ended_at DESC
      LIMIT ?
    ''', [limit]);
    return rows.map(_view).toList();
  }

  AllocationView _view(Map<String, dynamic> m) => AllocationView(
        allocation: RoomAllocation.fromMap(m),
        studentCode: m['student_code'] as String,
        studentName: m['student_name'] as String,
        roomNumber: m['room_number'] as String,
        houseName: m['house_name'] as String,
        houseId: m['house_id'] as int,
      );

  Future<int> occupiedInRoom(int roomId) async {
    final db = AppDatabase.instance.db;
    final r = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM room_allocations WHERE room_id = ? AND ended_at IS NULL',
        [roomId]);
    return (r.first['c'] as int?) ?? 0;
  }

  Future<int?> activeAllocationForStudent(int studentId) async {
    final db = AppDatabase.instance.db;
    final r = await db.query(
      'room_allocations',
      columns: ['id'],
      where: 'student_id = ? AND ended_at IS NULL',
      whereArgs: [studentId],
      limit: 1,
    );
    return r.isEmpty ? null : r.first['id'] as int;
  }

  Future<void> allocate({
    required int studentId,
    required int roomId,
    int? adminId,
  }) async {
    final db = AppDatabase.instance.db;
    await db.transaction((txn) async {
      final roomRows = await txn.rawQuery('''
        SELECT max_occupants, h.gender AS house_gender,
               (SELECT COUNT(*) FROM room_allocations
                 WHERE room_id = rooms.id AND ended_at IS NULL) AS occupied
        FROM rooms
        JOIN houses h ON h.id = rooms.house_id
        WHERE rooms.id = ?
      ''', [roomId]);
      if (roomRows.isEmpty) throw RoomFullException('Room not found');
      final maxOcc = roomRows.first['max_occupants'] as int;
      final occupied = roomRows.first['occupied'] as int;
      final houseGender = roomRows.first['house_gender'] as String?;

      if (occupied >= maxOcc) {
        throw RoomFullException(
            'Room is FULL ($occupied/$maxOcc). Cannot allocate.');
      }

      // Gender check
      final studentRows = await txn.query('students',
          columns: ['gender'], where: 'id = ?', whereArgs: [studentId], limit: 1);
      if (studentRows.isEmpty) throw RoomFullException('Student not found');
      final studentGender = studentRows.first['gender'] as String?;

      if (houseGender != null && studentGender != null &&
          houseGender != studentGender) {
        throw GenderMismatchException(
            'Cannot allocate: student is $studentGender but house is $houseGender.');
      }

      final ex = await txn.query('room_allocations',
          columns: ['id'],
          where: 'student_id = ? AND ended_at IS NULL',
          whereArgs: [studentId],
          limit: 1);
      if (ex.isNotEmpty) {
        throw RoomFullException(
            'Student already has an active room allocation.');
      }

      await txn.insert('room_allocations', {
        'student_id': studentId,
        'room_id': roomId,
        'allocated_at': DateTime.now().toIso8601String(),
        'allocated_by': adminId,
      });
      await txn.update(
        'students',
        {'accommodation_status': 'ACCOMMODATED'},
        where: 'id = ?',
        whereArgs: [studentId],
      );
    });
  }

  Future<void> endAllocation({
    required int allocationId,
    required String reason,
    int? newRoomId,
    int? adminId,
  }) async {
    final db = AppDatabase.instance.db;
    await db.transaction((txn) async {
      final rows = await txn.query('room_allocations',
          where: 'id = ?', whereArgs: [allocationId], limit: 1);
      if (rows.isEmpty) throw RoomFullException('Allocation not found');
      final studentId = rows.first['student_id'] as int;

      if (newRoomId != null) {
        final r = await txn.rawQuery('''
          SELECT max_occupants, h.gender AS house_gender,
                 (SELECT COUNT(*) FROM room_allocations
                   WHERE room_id = rooms.id AND ended_at IS NULL) AS occupied
          FROM rooms JOIN houses h ON h.id = rooms.house_id
          WHERE rooms.id = ?
        ''', [newRoomId]);
        if (r.isEmpty) throw RoomFullException('Target room not found');
        final maxOcc = r.first['max_occupants'] as int;
        final occupied = r.first['occupied'] as int;
        final houseGender = r.first['house_gender'] as String?;

        if (occupied >= maxOcc) {
          throw RoomFullException(
              'Target room is FULL ($occupied/$maxOcc). Cannot transfer.');
        }

        final sRows = await txn.query('students',
            columns: ['gender'],
            where: 'id = ?',
            whereArgs: [studentId],
            limit: 1);
        final studentGender = sRows.isEmpty
            ? null
            : (sRows.first['gender'] as String?);

        if (houseGender != null && studentGender != null &&
            houseGender != studentGender) {
          throw GenderMismatchException(
              'Cannot transfer: student is $studentGender but target house is $houseGender.');
        }
      }

      await txn.update(
        'room_allocations',
        {
          'ended_at': DateTime.now().toIso8601String(),
          'ended_reason': reason,
        },
        where: 'id = ?',
        whereArgs: [allocationId],
      );

      if (newRoomId != null) {
        await txn.insert('room_allocations', {
          'student_id': studentId,
          'room_id': newRoomId,
          'allocated_at': DateTime.now().toIso8601String(),
          'allocated_by': adminId,
        });
      } else {
        await txn.update(
          'students',
          {'accommodation_status': 'NOT_ACCOMMODATED'},
          where: 'id = ?',
          whereArgs: [studentId],
        );
      }
    });
  }
}
