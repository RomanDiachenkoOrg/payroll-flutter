import 'package:sqflite/sqflite.dart';

import '../../core/dates.dart';
import '../models/timesheet.dart';

class TimesheetConflictException implements Exception {
  TimesheetConflictException(this.message);
  final String message;

  @override
  String toString() => message;
}

class TimesheetRepository {
  TimesheetRepository(this._db);

  final Database _db;

  static const _select = '''
    SELECT t.*, e.first_name || ' ' || e.last_name AS employee_name,
           e.department_id AS department_id
    FROM timesheets t
    JOIN employees e ON e.id = t.employee_id
  ''';

  /// Lists timesheets, newest week first.
  ///
  /// [employeeId] restricts to one person (employee self-service),
  /// [departmentId] to a department (managers).
  Future<List<Timesheet>> list({
    TimesheetStatus? status,
    int? employeeId,
    int? departmentId,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (status != null) {
      where.add('t.status = ?');
      args.add(status.name);
    }
    if (employeeId != null) {
      where.add('t.employee_id = ?');
      args.add(employeeId);
    }
    if (departmentId != null) {
      where.add('e.department_id = ?');
      args.add(departmentId);
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await _db.rawQuery(
      '$_select $whereSql ORDER BY t.week_start DESC, employee_name COLLATE NOCASE',
      args,
    );
    return rows.map(Timesheet.fromMap).toList();
  }

  Future<Timesheet?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE t.id = ?', [id]);
    return rows.isEmpty ? null : Timesheet.fromMap(rows.first);
  }

  Future<int> pendingCount({int? departmentId}) async {
    final rows = await _db.rawQuery(
      'SELECT COUNT(*) FROM timesheets t JOIN employees e ON e.id = t.employee_id '
      "WHERE t.status = 'submitted'"
      '${departmentId != null ? ' AND e.department_id = ?' : ''}',
      [if (departmentId != null) departmentId],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  /// Inserts or updates a timesheet. Only one timesheet per employee and week.
  Future<int> save(Timesheet sheet) async {
    final existing = await _db.query(
      'timesheets',
      columns: ['id'],
      where: 'employee_id = ? AND week_start = ? AND id != ?',
      whereArgs: [sheet.employeeId, toIsoDate(sheet.weekStart), sheet.id ?? -1],
    );
    if (existing.isNotEmpty) {
      throw TimesheetConflictException(
          'A timesheet for the week of ${formatDate(sheet.weekStart)} already exists.');
    }
    if (sheet.id == null) {
      return _db.insert('timesheets', sheet.toMap());
    }
    await _db.update('timesheets', sheet.toMap(),
        where: 'id = ?', whereArgs: [sheet.id]);
    return sheet.id!;
  }

  Future<void> submit(int id) async {
    await _db.update(
      'timesheets',
      {
        'status': TimesheetStatus.submitted.name,
        'submitted_at': DateTime.now().toIso8601String(),
        'rejection_reason': null,
      },
      where: 'id = ? AND status IN (?, ?)',
      whereArgs: [
        id,
        TimesheetStatus.draft.name,
        TimesheetStatus.rejected.name,
      ],
    );
  }

  Future<void> approve(int id) async {
    await _setReviewed(id, TimesheetStatus.approved, null);
  }

  Future<void> reject(int id, String reason) async {
    await _setReviewed(id, TimesheetStatus.rejected, reason);
  }

  Future<void> _setReviewed(
      int id, TimesheetStatus status, String? reason) async {
    final count = await _db.update(
      'timesheets',
      {'status': status.name, 'rejection_reason': reason},
      where: 'id = ? AND status = ?',
      whereArgs: [id, TimesheetStatus.submitted.name],
    );
    if (count == 0) {
      throw StateError('Only submitted timesheets can be reviewed.');
    }
  }

  Future<void> delete(int id) async {
    await _db.delete('timesheets',
        where: 'id = ? AND status = ?',
        whereArgs: [id, TimesheetStatus.draft.name]);
  }

  /// Total approved hours per week for weeks starting within the period.
  Future<List<double>> approvedWeeklyTotals(
      DatabaseExecutor db, int employeeId, DateTime from, DateTime to) async {
    final rows = await db.rawQuery(
      'SELECT d0 + d1 + d2 + d3 + d4 + d5 + d6 AS total FROM timesheets '
      "WHERE employee_id = ? AND status = 'approved' "
      'AND week_start BETWEEN ? AND ?',
      [employeeId, toIsoDate(from), toIsoDate(to)],
    );
    return rows.map((r) => (r['total'] as num).toDouble()).toList();
  }
}
