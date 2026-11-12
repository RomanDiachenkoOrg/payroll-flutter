import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'schema.dart';
import 'seed.dart';

/// Owns the sqflite connection. The schema is created and demo data seeded
/// the first time the database file is created.
class AppDatabase {
  AppDatabase._(this.db);

  static const fileName = 'payroll.db';
  static const schemaVersion = 1;

  final Database db;

  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
    DateTime? today,
    bool seed = true,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath =
        path ?? p.join(await dbFactory.getDatabasesPath(), fileName);
    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async {
          await createSchema(db);
          if (seed) {
            await DatabaseSeeder(db, today: today ?? DateTime.now()).run();
          }
        },
      ),
    );
    return AppDatabase._(db);
  }

  Future<void> close() => db.close();
}
