import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../data/database/app_database.dart';

class ThemeNotifier extends StateNotifier<ThemeMode> {
  ThemeNotifier() : super(ThemeMode.light) {
    _load();
  }

  Future<void> _load() async {
    try {
      final db = AppDatabase.instance.db;
      final rows = await db.query(
        'activity_logs',
        columns: ['details'],
        where: 'action = ?',
        whereArgs: ['THEME_CHANGE'],
        orderBy: 'id DESC',
        limit: 1,
      );
      if (rows.isNotEmpty) {
        final d = (rows.first['details'] as String?) ?? '';
        state = d.contains('dark') ? ThemeMode.dark : ThemeMode.light;
      }
    } catch (_) {}
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    try {
      final db = AppDatabase.instance.db;
      await db.insert('activity_logs', {
        'admin_id': null,
        'action': 'THEME_CHANGE',
        'details': mode == ThemeMode.dark ? 'dark' : 'light',
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  void toggle() {
    setMode(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeNotifier, ThemeMode>((_) => ThemeNotifier());
