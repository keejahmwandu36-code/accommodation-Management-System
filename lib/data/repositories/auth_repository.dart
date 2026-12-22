import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../data/database/app_database.dart';
import '../models/administrator.dart';

class AuthRepository {
  Future<Administrator?> login(String username, String password) async {
    final db = AppDatabase.instance.db;
    final rows = await db.query(
      'administrators',
      where: 'username = ? AND is_active = 1',
      whereArgs: [username.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final row = rows.first;
    final stored = (row['password_hash'] as String).split(':');
    if (stored.length != 2) return null;
    final salt = stored[0];
    final expected = stored[1];
    final actual = sha256.convert(utf8.encode('$salt:$password')).toString();
    if (actual != expected) return null;

    final admin = Administrator.fromMap(row);
    await _log(admin.id, 'LOGIN', 'administrators', admin.id,
        'User ${admin.username} logged in');
    return admin;
  }

  Future<void> _log(int adminId, String action, String entity, int entityId,
      String details) async {
    final db = AppDatabase.instance.db;
    await db.insert('activity_logs', {
      'admin_id': adminId,
      'action': action,
      'entity': entity,
      'entity_id': entityId,
      'details': details,
      'created_at': DateTime.now().toIso8601String(),
    });
  }
}
