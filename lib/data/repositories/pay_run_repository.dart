import 'package:sqflite/sqflite.dart';

import '../../core/dates.dart';
import '../../domain/payroll_calculator.dart';
import '../models/employee.dart';
import '../models/pay_run.dart';
import '../models/payslip.dart';
import 'timesheet_repository.dart';

class PayRunException implements Exception {
  PayRunException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PayRunRepository {
  PayRunRepository(this._db, this._timesheets);

  final Database _db;
  final TimesheetRepository _timesheets;

  static const _select = '''
    SELECT r.*,
      COALESCE(SUM(p.gross), 0) AS total_gross,
      COALESCE(SUM(p.net), 0) AS total_net,
      COUNT(p.id) AS employee_count
    FROM pay_runs r
    LEFT JOIN payslips p ON p.pay_run_id = r.id
  ''';

  static const _payslipSelect = '''
    SELECT p.*, e.first_name || ' ' || e.last_name AS employee_name,
      d.name AS department_name, r.period_start, r.period_end, r.pay_date,
      r.status AS run_status
    FROM payslips p
    JOIN employees e ON e.id = p.employee_id
    JOIN departments d ON d.id = e.department_id
    JOIN pay_runs r ON r.id = p.pay_run_id
  ''';

  Future<List<PayRun>> list() async {
    final rows = await _db.rawQuery(
        '$_select GROUP BY r.id ORDER BY r.period_start DESC, r.id DESC');
    return rows.map(PayRun.fromMap).toList();
  }

  Future<PayRun?> byId(int id) async {
    final rows =
        await _db.rawQuery('$_select WHERE r.id = ? GROUP BY r.id', [id]);
    return rows.isEmpty ? null : PayRun.fromMap(rows.first);
  }

  Future<PayRun?> lastPaid() async {
    final rows = await _db.rawQuery(
        "$_select WHERE r.status = 'paid' GROUP BY r.id "
        'ORDER BY r.period_end DESC LIMIT 1');
    return rows.isEmpty ? null : PayRun.fromMap(rows.first);
  }

  /// Most recent pay runs, oldest first (for the dashboard chart).
  Future<List<PayRun>> recent({int limit = 6}) async {
    final rows = await _db.rawQuery(
        '$_select GROUP BY r.id ORDER BY r.period_start DESC LIMIT ?',
        [limit]);
    return rows.map(PayRun.fromMap).toList().reversed.toList();
  }

  Future<DateTime?> nextPayDate() async {
    final rows = await _db.query('pay_runs',
        columns: ['pay_date'],
        where: 'status != ?',
        whereArgs: [PayRunStatus.paid.name],
        orderBy: 'pay_date ASC',
        limit: 1);
    if (rows.isEmpty) return null;
    return DateTime.parse(rows.first['pay_date'] as String);
  }

  Future<int> create({
    required DateTime periodStart,
    required DateTime periodEnd,
    required DateTime payDate,
  }) async {
    if (periodEnd.isBefore(periodStart)) {
      throw PayRunException('Period end must be after period start.');
    }
    final overlapping = await _db.query(
      'pay_runs',
      columns: ['id'],
      where: 'period_start <= ? AND period_end >= ?',
      whereArgs: [toIsoDate(periodEnd), toIsoDate(periodStart)],
    );
    if (overlapping.isNotEmpty) {
      throw PayRunException('A pay run already covers part of this period.');
    }
    return _db.insert(
      'pay_runs',
      PayRun(periodStart: periodStart, periodEnd: periodEnd, payDate: payDate)
          .toMap(),
    );
  }

  /// (Re)calculates payslips for every active employee hired before the end
  /// of the period. Hourly pay is based on approved timesheets.
  Future<void> calculate(int runId, PayrollCalculator calculator) async {
    final run = await byId(runId);
    if (run == null) throw PayRunException('Pay run not found.');
    if (run.status == PayRunStatus.approved) {
      throw PayRunException('Approved pay runs cannot be recalculated.');
    }
    await _db.transaction((txn) async {
      await txn.delete('payslips', where: 'pay_run_id = ?', whereArgs: [runId]);
      final employees = await txn.query('employees',
          where: 'active = 1 AND hire_date <= ?',
          whereArgs: [toIsoDate(run.periodEnd)]);
      for (final row in employees) {
        final employee = Employee.fromMap(row);
        final weekly = employee.payType == PayType.hourly
            ? await _timesheets.approvedWeeklyTotals(
                txn, employee.id!, run.periodStart, run.periodEnd)
            : const <double>[];
        final r = calculator.calculate(employee, weeklyHours: weekly);
        await txn.insert(
          'payslips',
          Payslip(
            payRunId: runId,
            employeeId: employee.id!,
            gross: r.gross,
            regularHours: r.regularHours,
            overtimeHours: r.overtimeHours,
            incomeTax: r.incomeTax,
            socialContribution: r.socialContribution,
            pension: r.pension,
            otherDeductions: r.otherDeductions,
            net: r.net,
          ).toMap(),
        );
      }
      await txn.update('pay_runs', {'status': PayRunStatus.calculated.name},
          where: 'id = ?', whereArgs: [runId]);
    });
  }

  Future<void> approve(int runId) =>
      _transition(runId, PayRunStatus.calculated, PayRunStatus.approved);

  Future<void> markPaid(int runId) =>
      _transition(runId, PayRunStatus.approved, PayRunStatus.paid);

  Future<void> _transition(
      int runId, PayRunStatus from, PayRunStatus to) async {
    final count = await _db.update('pay_runs', {'status': to.name},
        where: 'id = ? AND status = ?', whereArgs: [runId, from.name]);
    if (count == 0) {
      throw PayRunException(
          'Pay run must be ${from.label.toLowerCase()} to be marked ${to.label.toLowerCase()}.');
    }
  }

  Future<void> delete(int runId) async {
    final count = await _db.delete('pay_runs',
        where: 'id = ? AND status IN (?, ?)',
        whereArgs: [runId, PayRunStatus.draft.name, PayRunStatus.calculated.name]);
    if (count == 0) {
      throw PayRunException('Only draft or calculated pay runs can be deleted.');
    }
  }

  Future<List<Payslip>> payslipsForRun(int runId) async {
    final rows = await _db.rawQuery(
        '$_payslipSelect WHERE p.pay_run_id = ? '
        'ORDER BY department_name COLLATE NOCASE, employee_name COLLATE NOCASE',
        [runId]);
    return rows.map(Payslip.fromMap).toList();
  }

  Future<List<Payslip>> payslipsForEmployee(int employeeId,
      {bool releasedOnly = false}) async {
    final rows = await _db.rawQuery(
        '$_payslipSelect WHERE p.employee_id = ?'
        "${releasedOnly ? " AND r.status IN ('approved', 'paid')" : ''} "
        'ORDER BY r.period_start DESC',
        [employeeId]);
    return rows.map(Payslip.fromMap).toList();
  }

  Future<Payslip?> payslipById(int id) async {
    final rows = await _db.rawQuery('$_payslipSelect WHERE p.id = ?', [id]);
    return rows.isEmpty ? null : Payslip.fromMap(rows.first);
  }
}
