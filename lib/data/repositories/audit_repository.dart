import 'package:sqflite/sqflite.dart';

import '../models/audit_entry.dart';

class AuditRepository {
  AuditRepository(this._db);

  final Database _db;

  Future<void> log({
    required String userEmail,
    required String action,
    required String entity,
    int? entityId,
    String details = '',
  }) async {
    await _db.insert(
      'audit_log',
      AuditEntry(
        timestamp: DateTime.now(),
        userEmail: userEmail,
        action: action,
        entity: entity,
        entityId: entityId,
        details: details,
      ).toMap(),
    );
  }

  Future<List<String>> actions() async {
    final rows = await _db.rawQuery(
        'SELECT DISTINCT action FROM audit_log ORDER BY action');
    return rows.map((r) => r['action'] as String).toList();
  }

  Future<List<AuditEntry>> list({String? action, String search = '', int limit = 200}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (action != null) {
      where.add('action = ?');
      args.add(action);
    }
    if (search.trim().isNotEmpty) {
      final like = '%${search.trim().toLowerCase()}%';
      where.add('(LOWER(user_email) LIKE ? OR LOWER(details) LIKE ? OR LOWER(entity) LIKE ?)');
      args.addAll([like, like, like]);
    }
    final rows = await _db.query(
      'audit_log',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return rows.map(AuditEntry.fromMap).toList();
  }
}
