import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../data/database/app_database.dart';
import '../models/room.dart';

class RoomRepository {
  Future<List<RoomWithOccupancy>> listByHouse(int houseId) async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT r.id, r.house_id, r.room_number, r.max_occupants,
             (SELECT COUNT(*) FROM room_allocations a
               WHERE a.room_id = r.id AND a.ended_at IS NULL) AS occupied
      FROM rooms r
      WHERE r.house_id = ?
      ORDER BY r.room_number COLLATE NOCASE
    ''', [houseId]);
    return rows
        .map((m) => RoomWithOccupancy(
              room: Room.fromMap(m),
              occupied: (m['occupied'] as int?) ?? 0,
            ))
        .toList();
  }

  Future<List<RoomWithOccupancy>> listAll() async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT r.id, r.house_id, r.room_number, r.max_occupants,
             (SELECT COUNT(*) FROM room_allocations a
               WHERE a.room_id = r.id AND a.ended_at IS NULL) AS occupied
      FROM rooms r
      ORDER BY r.house_id, r.room_number COLLATE NOCASE
    ''');
    return rows
        .map((m) => RoomWithOccupancy(
              room: Room.fromMap(m),
              occupied: (m['occupied'] as int?) ?? 0,
            ))
        .toList();
  }

  Future<int> create(int houseId, String roomNumber, int maxOccupants) async {
    final db = AppDatabase.instance.db;
    return db.insert('rooms', {
      'house_id': houseId,
      'room_number': roomNumber.trim(),
      'max_occupants': maxOccupants,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> update(
      int id, String roomNumber, int maxOccupants) async {
    final db = AppDatabase.instance.db;
    await db.update(
      'rooms',
      {'room_number': roomNumber.trim(), 'max_occupants': maxOccupants},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> activeAllocations(int roomId) async {
    final db = AppDatabase.instance.db;
    final r = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM room_allocations WHERE room_id = ? AND ended_at IS NULL',
        [roomId]);
    return (r.first['c'] as int?) ?? 0;
  }

  Future<void> delete(int id) async {
    final db = AppDatabase.instance.db;
    await db.delete('rooms', where: 'id = ?', whereArgs: [id]);
  }
}
