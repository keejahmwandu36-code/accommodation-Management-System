import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../data/database/app_database.dart';
import '../models/house.dart';

class HouseRepository {
  Future<List<HouseStats>> listWithStats() async {
    final db = AppDatabase.instance.db;
    final rows = await db.rawQuery('''
      SELECT h.id, h.name, h.code, h.notes,
             (SELECT COUNT(*) FROM rooms r WHERE r.house_id = h.id) AS room_count,
             (SELECT COALESCE(SUM(r.max_occupants),0) FROM rooms r WHERE r.house_id = h.id) AS total_beds,
             (SELECT COUNT(*) FROM room_allocations a
                JOIN rooms r ON r.id = a.room_id
               WHERE r.house_id = h.id AND a.ended_at IS NULL) AS occupied_beds
      FROM houses h
      ORDER BY h.name COLLATE NOCASE
    ''');
    return rows
        .map((m) => HouseStats(
              house: House.fromMap(m),
              roomCount: (m['room_count'] as int?) ?? 0,
              totalBeds: (m['total_beds'] as int?) ?? 0,
              occupiedBeds: (m['occupied_beds'] as int?) ?? 0,
            ))
        .toList();
  }

  Future<int> create(String name, String? code, String? notes) async {
    final db = AppDatabase.instance.db;
    return db.insert('houses', {
      'name': name.trim(),
      'code': code?.trim(),
      'notes': notes?.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> update(int id, String name, String? code, String? notes) async {
    final db = AppDatabase.instance.db;
    await db.update(
      'houses',
      {'name': name.trim(), 'code': code?.trim(), 'notes': notes?.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> activeAllocationsInHouse(int houseId) async {
    final db = AppDatabase.instance.db;
    final r = await db.rawQuery('''
      SELECT COUNT(*) AS c FROM room_allocations a
      JOIN rooms r ON r.id = a.room_id
      WHERE r.house_id = ? AND a.ended_at IS NULL
    ''', [houseId]);
    return (r.first['c'] as int?) ?? 0;
  }

  Future<int> roomsInHouse(int houseId) async {
    final db = AppDatabase.instance.db;
    final r = await db.rawQuery(
        'SELECT COUNT(*) AS c FROM rooms WHERE house_id = ?', [houseId]);
    return (r.first['c'] as int?) ?? 0;
  }

  Future<void> delete(int id) async {
    final db = AppDatabase.instance.db;
    await db.delete('houses', where: 'id = ?', whereArgs: [id]);
  }
}
