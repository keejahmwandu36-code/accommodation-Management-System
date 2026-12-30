import '../../data/database/app_database.dart';
import '../models/house.dart';

class HouseRepository {
  Future<List<HouseStats>> listWithStats({String? genderFilter}) async {
    final db = AppDatabase.instance.db;
    final args = <Object?>[];
    final where = <String>[];
    if (genderFilter != null && genderFilter.isNotEmpty) {
      where.add('h.gender = ?');
      args.add(genderFilter);
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT h.id, h.name, h.code, h.notes, h.gender,
             (SELECT COUNT(*) FROM rooms r WHERE r.house_id = h.id) AS room_count,
             (SELECT COALESCE(SUM(r.max_occupants),0) FROM rooms r WHERE r.house_id = h.id) AS total_beds,
             (SELECT COUNT(*) FROM room_allocations a
                JOIN rooms r ON r.id = a.room_id
               WHERE r.house_id = h.id AND a.ended_at IS NULL) AS occupied_beds
      FROM houses h
      $whereSql
      ORDER BY h.name COLLATE NOCASE
    ''', args);
    return rows
        .map((m) => HouseStats(
              house: House.fromMap(m),
              roomCount: (m['room_count'] as int?) ?? 0,
              totalBeds: (m['total_beds'] as int?) ?? 0,
              occupiedBeds: (m['occupied_beds'] as int?) ?? 0,
            ))
        .toList();
  }

  Future<List<House>> listByGender(String gender) async {
    final db = AppDatabase.instance.db;
    final rows = await db.query(
      'houses',
      where: 'gender = ?',
      whereArgs: [gender],
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(House.fromMap).toList();
  }

  Future<int> create(String name, String? code, String? notes,
      {required String gender}) async {
    final db = AppDatabase.instance.db;
    return db.insert('houses', {
      'name': name.trim(),
      'code': code?.trim(),
      'notes': notes?.trim(),
      'gender': gender,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> update(int id, String name, String? code, String? notes,
      {required String gender}) async {
    final db = AppDatabase.instance.db;
    await db.update(
      'houses',
      {
        'name': name.trim(),
        'code': code?.trim(),
        'notes': notes?.trim(),
        'gender': gender,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setGender(int id, String gender) async {
    final db = AppDatabase.instance.db;
    await db.update('houses', {'gender': gender},
        where: 'id = ?', whereArgs: [id]);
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

  Future<List<House>> listUnclassified() async {
    final db = AppDatabase.instance.db;
    final rows = await db.query('houses',
        where: 'gender IS NULL', orderBy: 'name COLLATE NOCASE');
    return rows.map(House.fromMap).toList();
  }
}
