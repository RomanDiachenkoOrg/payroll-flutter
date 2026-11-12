import 'package:sqflite/sqflite.dart';

import '../models/employee.dart';
import '../models/salary_change.dart';

enum EmployeeStatusFilter { all, active, inactive }

enum EmployeeSort {
  name('Name'),
  hireDate('Hire date'),
  department('Department');

  const EmployeeSort(this.label);
  final String label;
}

class EmployeeQuery {
  const EmployeeQuery({
    this.search = '',
    this.departmentId,
    this.status = EmployeeStatusFilter.active,
    this.sort = EmployeeSort.name,
    this.ascending = true,
    this.page = 0,
    this.pageSize = 10,
  });

  final String search;
  final int? departmentId;
  final EmployeeStatusFilter status;
  final EmployeeSort sort;
  final bool ascending;

  /// Zero based page index.
  final int page;
  final int pageSize;

  EmployeeQuery copyWith({
    String? search,
    int? departmentId,
    bool clearDepartment = false,
    EmployeeStatusFilter? status,
    EmployeeSort? sort,
    bool? ascending,
    int? page,
  }) =>
      EmployeeQuery(
        search: search ?? this.search,
        departmentId:
            clearDepartment ? null : (departmentId ?? this.departmentId),
        status: status ?? this.status,
        sort: sort ?? this.sort,
        ascending: ascending ?? this.ascending,
        page: page ?? this.page,
        pageSize: pageSize,
      );
}

class Paged<T> {
  const Paged(this.items, this.total, this.page, this.pageSize);

  final List<T> items;
  final int total;
  final int page;
  final int pageSize;

  int get pageCount => total ~/ pageSize;
  bool get hasPrevious => page > 0;
  bool get hasNext => page + 1 < pageCount;
  int get firstIndex => total == 0 ? 0 : page * pageSize + 1;
  int get lastIndex => page * pageSize + items.length;
}

class EmployeeRepository {
  EmployeeRepository(this._db);

  final Database _db;

  static const _select = '''
    SELECT e.*, d.name AS department_name
    FROM employees e
    JOIN departments d ON d.id = e.department_id
  ''';

  Future<Paged<Employee>> query(EmployeeQuery q) async {
    final where = <String>[];
    final args = <Object?>[];
    if (q.search.trim().isNotEmpty) {
      final like = '%${q.search.trim().toLowerCase()}%';
      where.add('(LOWER(e.first_name || \' \' || e.last_name) LIKE ? '
          'OR LOWER(e.email) LIKE ? OR LOWER(e.job_title) LIKE ?)');
      args.addAll([like, like, like]);
    }
    if (q.departmentId != null) {
      where.add('e.department_id = ?');
      args.add(q.departmentId);
    }
    switch (q.status) {
      case EmployeeStatusFilter.active:
        where.add('e.active = 1');
      case EmployeeStatusFilter.inactive:
        where.add('e.active = 0');
      case EmployeeStatusFilter.all:
        break;
    }
    final whereSql = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final dir = q.ascending ? 'ASC' : 'DESC';
    final orderBy = switch (q.sort) {
      EmployeeSort.name =>
        'e.last_name COLLATE NOCASE $dir, e.first_name COLLATE NOCASE $dir',
      EmployeeSort.hireDate => 'e.hire_date $dir, e.last_name COLLATE NOCASE',
      EmployeeSort.department =>
        'd.name COLLATE NOCASE $dir, e.last_name COLLATE NOCASE',
    };

    final countRows = await _db.rawQuery(
        'SELECT COUNT(*) AS c FROM employees e '
        'JOIN departments d ON d.id = e.department_id $whereSql',
        args);
    final total = Sqflite.firstIntValue(countRows) ?? 0;

    final rows = await _db.rawQuery(
      '$_select $whereSql ORDER BY $orderBy LIMIT ? OFFSET ?',
      [...args, q.pageSize, q.page * q.pageSize],
    );
    return Paged(
        rows.map(Employee.fromMap).toList(), total, q.page, q.pageSize);
  }

  Future<List<Employee>> activeEmployees() async {
    final rows = await _db.rawQuery(
        '$_select WHERE e.active = 1 ORDER BY e.last_name COLLATE NOCASE');
    return rows.map(Employee.fromMap).toList();
  }

  Future<List<Employee>> byDepartment(int departmentId) async {
    final rows = await _db.rawQuery(
        '$_select WHERE e.department_id = ? AND e.active = 1 '
        'ORDER BY e.last_name COLLATE NOCASE',
        [departmentId]);
    return rows.map(Employee.fromMap).toList();
  }

  Future<Employee?> byId(int id) async {
    final rows = await _db.rawQuery('$_select WHERE e.id = ?', [id]);
    return rows.isEmpty ? null : Employee.fromMap(rows.first);
  }

  Future<bool> emailExists(String email, {int? excludeId}) async {
    final rows = await _db.query(
      'employees',
      columns: ['id'],
      where: 'LOWER(email) = ? AND id != ?',
      whereArgs: [email.trim().toLowerCase(), excludeId ?? -1],
    );
    return rows.isNotEmpty;
  }

  Future<int> insert(Employee employee) async {
    return _db.transaction((txn) async {
      final id = await txn.insert('employees', employee.toMap());
      await txn.insert(
        'salary_history',
        SalaryChange(
          employeeId: id,
          effectiveDate: employee.hireDate,
          amount: employee.payType == PayType.salaried
              ? employee.annualSalary
              : employee.hourlyRate,
          reason: 'Starting pay',
        ).toMap(),
      );
      return id;
    });
  }

  Future<void> update(Employee employee) async {
    await _db.update('employees', employee.toMap(),
        where: 'id = ?', whereArgs: [employee.id]);
  }

  Future<void> setActive(int id, bool active) async {
    await _db.update('employees', {'active': active ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<int> headcount() async {
    final rows = await _db
        .rawQuery('SELECT COUNT(*) FROM employees WHERE active = 1');
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<List<SalaryChange>> salaryHistory(int employeeId) async {
    final rows = await _db.query('salary_history',
        where: 'employee_id = ?',
        whereArgs: [employeeId],
        orderBy: 'effective_date DESC, id DESC');
    return rows.map(SalaryChange.fromMap).toList();
  }

  /// Records a pay change and updates the employee's current pay.
  Future<void> addSalaryChange(Employee employee, SalaryChange change) async {
    await _db.transaction((txn) async {
      await txn.insert('salary_history', change.toMap());
      await txn.update(
        'employees',
        employee.payType == PayType.salaried
            ? {'annual_salary': change.amount}
            : {'hourly_rate': change.amount},
        where: 'id = ?',
        whereArgs: [employee.id],
      );
    });
  }
}
