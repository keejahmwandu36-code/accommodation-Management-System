import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'migrations.dart';
import 'seed.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;
  Database get db => _db!;

  Future<void> open() async {
    if (_db != null) return;
    final dir = await getApplicationSupportDirectory();
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final path = p.join(dir.path, 'school_accommodation.db');

    _db = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          await db.execute('PRAGMA journal_mode = WAL');
          await db.execute('PRAGMA synchronous = NORMAL');
          await db.execute('PRAGMA temp_store = MEMORY');
          await db.execute('PRAGMA cache_size = -20000');
          await db.execute('PRAGMA mmap_size = 134217728');
        },
        onCreate: (db, v) async {
          await Migrations.onCreate(db);
        },
        onOpen: (db) async {
          await Migrations.ensureIndexes(db);
          await Migrations.ensureGenderSchema(db);
          await Migrations.ensurePaymentSeasonSchema(db);
        },
      ),
    );
  }

  Future<void> seedDefaults() async {
    await Seed.run(db);
  }
}
