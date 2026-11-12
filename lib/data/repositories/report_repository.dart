import 'package:sqflite/sqflite.dart';

import '../../core/dates.dart';

class DepartmentCost {
  const DepartmentCost({
    required this.department,
    required this.headcount,
    required this.gross,
    required this.employerSocial,
    required this.net,
  });

  final String department;
  final int headcount;
  final double gross;

  /// Employer-side social contribution (mirrors the employee rate).
  final double employerSocial;
  final double net;

  double get totalCost => gross + employerSocial;
}

class ReportRepository {
  ReportRepository(this._db);

  final Database _db;

  /// Payroll cost per department for approved and paid runs whose period
  /// falls inside [from]..[to].
  Future<List<DepartmentCost>> costByDepartment(
      DateTime from, DateTime to) async {
    final rows = await _db.rawQuery('''
      SELECT d.name AS department,
        COUNT(DISTINCT p.employee_id) AS headcount,
        COALESCE(SUM(p.gross), 0) AS gross,
        COALESCE(SUM(p.social), 0) AS social,
        COALESCE(SUM(p.net), 0) AS net
      FROM departments d
      LEFT JOIN employees e ON e.department_id = d.id
      LEFT JOIN payslips p ON p.employee_id = e.id
        AND p.pay_run_id IN (
          SELECT id FROM pay_runs
          WHERE status IN ('approved', 'paid')
            AND period_start >= ? AND period_end <= ?)
      GROUP BY d.id
      ORDER BY d.name COLLATE NOCASE
    ''', [toIsoDate(from), toIsoDate(to)]);
    return rows
        .map((r) => DepartmentCost(
              department: r['department'] as String,
              headcount: r['headcount'] as int,
              gross: (r['gross'] as num).toDouble(),
              employerSocial: (r['social'] as num).toDouble(),
              net: (r['net'] as num).toDouble(),
            ))
        .toList();
  }
}
