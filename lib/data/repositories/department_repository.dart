import 'package:sqflite/sqflite.dart';

import '../models/department.dart';

class DepartmentInUseException implements Exception {
  DepartmentInUseException(this.message);
  final String message;

  @override
  String toString() => message;
}

class DepartmentRepository {
  DepartmentRepository(this._db);

  final Database _db;

  Future<List<Department>> all() async {
    final rows = await _db.rawQuery('''
      SELECT d.*,
        (SELECT COUNT(*) FROM employees e
          WHERE e.department_id = d.id AND e.active = 1) AS active_employees
      FROM departments d
      ORDER BY d.name COLLATE NOCASE
    ''');
    return rows.map(Department.fromMap).toList();
  }

  Future<Department?> byId(int id) async {
    final rows =
        await _db.query('departments', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Department.fromMap(rows.first);
  }

  Future<bool> nameExists(String name, {int? excludeId}) async {
    final rows = await _db.query(
      'departments',
      columns: ['id'],
      where: 'LOWER(name) = LOWER(?) AND id != ?',
      whereArgs: [name.trim(), excludeId ?? -1],
    );
    return rows.isNotEmpty;
  }

  Future<int> insert(Department department) =>
      _db.insert('departments', department.toMap());

  Future<void> update(Department department) async {
    await _db.update('departments', department.toMap(),
        where: 'id = ?', whereArgs: [department.id]);
  }

  /// Deletes a department. Departments that still have employees cannot be
  /// removed; staff must be moved to another department first.
  Future<void> delete(int id) async {
    final counts = await _db.rawQuery('''
      SELECT
        SUM(CASE WHEN active = 1 THEN 1 ELSE 0 END) AS active_count,
        COUNT(*) AS total_count
      FROM employees WHERE department_id = ?
    ''', [id]);
    final active = (counts.first['active_count'] as int?) ?? 0;
    final total = (counts.first['total_count'] as int?) ?? 0;
    if (active > 0) {
      throw DepartmentInUseException(
          'Cannot delete a department with $active active employee(s).');
    }
    if (total > 0) {
      throw DepartmentInUseException(
          'This department still has $total former employee record(s). '
          'Reassign them before deleting.');
    }
    await _db.delete('departments', where: 'id = ?', whereArgs: [id]);
  }
}
