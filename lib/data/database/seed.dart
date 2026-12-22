import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class Seed {
  static Future<void> run(Database db) async {
    await db.insert('payment_categories',
        {'code': 'THREE_MONTH_FIXED', 'label': 'Three-Month Fixed'},
        conflictAlgorithm: ConflictAlgorithm.ignore);
    await db.insert('payment_categories',
        {'code': 'RESIDENTIAL_MONTHLY', 'label': 'Residential Monthly'},
        conflictAlgorithm: ConflictAlgorithm.ignore);
    await db.insert('payment_categories',
        {'code': 'DAILY_ACCOMMODATION', 'label': 'Daily Accommodation'},
        conflictAlgorithm: ConflictAlgorithm.ignore);

    final existing = await db
        .query('administrators', where: 'username = ?', whereArgs: ['admin']);
    if (existing.isEmpty) {
      final salt = _randomSalt();
      final hash = _hash('admin123', salt);
      await db.insert('administrators', {
        'username': 'admin',
        'password_hash': '$salt:$hash',
        'full_name': 'System Administrator',
        'role': 'ADMIN',
        'is_active': 1,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  static String _randomSalt() {
    final rnd = Random.secure();
    return List.generate(
            16, (_) => rnd.nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static String _hash(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }
}
