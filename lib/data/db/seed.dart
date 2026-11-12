import 'package:sqflite/sqflite.dart';

import '../../core/dates.dart';
import '../../domain/password_hasher.dart';
import '../../domain/payroll_calculator.dart';
import '../models/employee.dart';
import '../models/tax_settings.dart';

const demoPassword = 'Passw0rd!';

class _Dept {
  const _Dept(this.name, this.code, this.costCenter);
  final String name;
  final String code;
  final String costCenter;
}

class _Emp {
  const _Emp(
    this.first,
    this.last,
    this.dept,
    this.title,
    this.payType,
    this.amount,
    this.hireDate, {
    this.active = true,
    this.pension = false,
    this.other = 0,
  });

  final String first;
  final String last;
  final String dept;
  final String title;
  final PayType payType;

  /// Annual salary or hourly rate depending on [payType].
  final double amount;
  final String hireDate;
  final bool active;
  final bool pension;
  final double other;

  String get email => '${first.toLowerCase()}.${last.toLowerCase()}@acme.test';
}

const _departments = [
  _Dept('Engineering', 'ENG', 'CC-100'),
  _Dept('Finance', 'FIN', 'CC-200'),
  _Dept('Sales', 'SAL', 'CC-300'),
  _Dept('Operations', 'OPS', 'CC-400'),
  _Dept('HR', 'HR', 'CC-500'),
];

const _s = PayType.salaried;
const _h = PayType.hourly;

const _employees = [
  // Engineering
  _Emp('Michael', 'Brooks', 'ENG', 'Engineering Manager', _s, 132000, '2018-04-02',
      pension: true, other: 120),
  _Emp('Priya', 'Nair', 'ENG', 'Senior Software Engineer', _s, 118000, '2019-09-16',
      pension: true, other: 120),
  _Emp('Daniel', 'Okafor', 'ENG', 'Software Engineer', _s, 96000, '2021-02-01',
      other: 120),
  _Emp('Emily', 'Carter', 'ENG', 'Support Engineer', _h, 32.5, '2022-06-13',
      pension: true, other: 25),
  _Emp('Lucas', 'Meyer', 'ENG', 'QA Engineer', _s, 84000, '2020-11-09'),
  _Emp('Hannah', 'Lee', 'ENG', 'DevOps Engineer', _s, 104000, '2023-03-20',
      pension: true),
  _Emp('Tom', 'Fischer', 'ENG', 'Junior Developer', _h, 27, '2024-01-08',
      active: false),
  // Finance
  _Emp('Grace', 'Wilson', 'FIN', 'Finance Manager', _s, 112000, '2017-07-03',
      pension: true, other: 120),
  _Emp('Omar', 'Haddad', 'FIN', 'Payroll Specialist', _s, 68000, '2020-05-18',
      other: 25),
  _Emp('Julia', 'Novak', 'FIN', 'Accountant', _s, 72000, '2021-10-04',
      pension: true),
  _Emp('Ben', 'Turner', 'FIN', 'Accounts Clerk', _h, 22, '2023-08-28'),
  // Sales
  _Emp('Sarah', 'Kim', 'SAL', 'Sales Manager', _s, 105000, '2019-01-14',
      pension: true, other: 120),
  _Emp('Carlos', 'Rivera', 'SAL', 'Account Executive', _s, 78000, '2021-04-12',
      other: 40),
  _Emp('Mia', 'Johansson', 'SAL', 'Account Executive', _s, 76000, '2022-09-05'),
  _Emp('Noah', 'Bennett', 'SAL', 'Sales Development Rep', _h, 24, '2024-03-04'),
  _Emp('Chloe', 'Dubois', 'SAL', 'Sales Assistant', _h, 19.5, '2022-02-21',
      active: false),
  // Operations
  _Emp('James', 'OConnor', 'OPS', 'Operations Lead', _s, 88000, '2018-10-22',
      pension: true, other: 120),
  _Emp('Aisha', 'Bello', 'OPS', 'Warehouse Associate', _h, 18.75, '2021-06-07',
      other: 15),
  _Emp('Victor', 'Santos', 'OPS', 'Forklift Operator', _h, 21, '2020-03-30',
      pension: true, other: 15),
  _Emp('Lena', 'Schulz', 'OPS', 'Logistics Coordinator', _s, 61000, '2022-11-14'),
  _Emp('Ethan', 'Price', 'OPS', 'Warehouse Associate', _h, 18.75, '2023-05-15',
      other: 15),
  _Emp('Zoe', 'Martin', 'OPS', 'Shift Supervisor', _h, 26, '2019-08-19',
      pension: true, other: 15, active: false),
  // HR
  _Emp('Alex', 'Morgan', 'HR', 'HR Director', _s, 115000, '2016-02-08',
      pension: true, other: 120),
  _Emp('Nina', 'Petrova', 'HR', 'HR Generalist', _s, 64000, '2021-08-23',
      other: 25),
  _Emp('Sam', 'Adams', 'HR', 'Recruiter', _h, 28, '2024-06-03'),
];

const _deductionTypes = {
  'Health insurance': 120.0,
  'Dental plan': 25.0,
  'Commuter pass': 40.0,
  'Union dues': 15.0,
};

/// Populates an empty database with a realistic demo company.
class DatabaseSeeder {
  DatabaseSeeder(this.db, {required DateTime today}) : today = dateOnly(today);

  final Database db;
  final DateTime today;
  final _hasher = const PasswordHasher();
  final _calc = const PayrollCalculator(TaxSettings.defaults);

  final _deptIds = <String, int>{};
  final _employeeIds = <String, int>{};
  final _seeded = <int, Employee>{};

  Future<void> run() async {
    await db.transaction((txn) async {
      await _seedSettings(txn);
      await _seedDepartments(txn);
      await _seedEmployees(txn);
      await _seedUsers(txn);
      await _seedTimesheets(txn);
      await _seedPayRuns(txn);
      await _seedAudit(txn);
    });
  }

  Future<void> _seedSettings(Transaction txn) async {
    for (final entry in TaxSettings.defaults.toMap().entries) {
      await txn.insert('settings', {'key': entry.key, 'value': entry.value});
    }
    for (final entry in _deductionTypes.entries) {
      await txn.insert('deduction_types',
          {'name': entry.key, 'default_amount': entry.value});
    }
  }

  Future<void> _seedDepartments(Transaction txn) async {
    for (final d in _departments) {
      _deptIds[d.code] = await txn.insert('departments',
          {'name': d.name, 'code': d.code, 'cost_center': d.costCenter});
    }
  }

  Future<void> _seedEmployees(Transaction txn) async {
    for (final e in _employees) {
      final employee = Employee(
        firstName: e.first,
        lastName: e.last == 'OConnor' ? "O'Connor" : e.last,
        email: e.email,
        departmentId: _deptIds[e.dept]!,
        jobTitle: e.title,
        payType: e.payType,
        annualSalary: e.payType == PayType.salaried ? e.amount : 0,
        hourlyRate: e.payType == PayType.hourly ? e.amount : 0,
        hireDate: DateTime.parse(e.hireDate),
        active: e.active,
        pensionOptIn: e.pension,
        otherDeductions: e.other,
      );
      final id = await txn.insert('employees', employee.toMap());
      _employeeIds[e.email] = id;
      _seeded[id] = employee.copyWith(id: id);

      // Salary history: starting pay, plus a raise for long-tenured staff.
      final hire = DateTime.parse(e.hireDate);
      final hasRaise = today.difference(hire).inDays > 400;
      final starting = hasRaise
          ? (e.payType == PayType.salaried
              ? (e.amount * 0.92 / 500).round() * 500.0
              : double.parse((e.amount * 0.92).toStringAsFixed(2)))
          : e.amount;
      await txn.insert('salary_history', {
        'employee_id': id,
        'effective_date': e.hireDate,
        'amount': starting,
        'reason': 'Starting pay',
      });
      if (hasRaise) {
        final raiseDate = DateTime(today.year - 1, hire.month, 1);
        await txn.insert('salary_history', {
          'employee_id': id,
          'effective_date': toIsoDate(raiseDate),
          'amount': e.amount,
          'reason': 'Annual review',
        });
      }
    }
  }

  Future<void> _seedUsers(Transaction txn) async {
    final hash = _hasher.hash(demoPassword);
    Future<void> add(String email, String name, String role, String empEmail,
        String dept) async {
      await txn.insert('users', {
        'email': email,
        'display_name': name,
        'password_hash': hash,
        'role': role,
        'employee_id': _employeeIds[empEmail],
        'department_id': _deptIds[dept],
      });
    }

    await add('admin@acme.test', 'Alex Morgan', 'admin',
        'alex.morgan@acme.test', 'HR');
    await add('manager@acme.test', 'Michael Brooks', 'manager',
        'michael.brooks@acme.test', 'ENG');
    await add('employee@acme.test', 'Emily Carter', 'employee',
        'emily.carter@acme.test', 'ENG');
    await add('sarah.kim@acme.test', 'Sarah Kim', 'manager',
        'sarah.kim@acme.test', 'SAL');
  }

  /// Every Monday whose week starts within [from]..[to].
  Iterable<DateTime> _mondays(DateTime from, DateTime to) sync* {
    var d = startOfWeek(from);
    if (d.isBefore(from)) d = DateTime(d.year, d.month, d.day + 7);
    while (!d.isAfter(to)) {
      yield d;
      d = DateTime(d.year, d.month, d.day + 7);
    }
  }

  List<double> _weekHours(int seed) {
    // Most weeks are a standard 40h week; some include overtime.
    switch (seed % 5) {
      case 1:
        return [9, 9, 8, 10, 8, 0, 0];
      case 3:
        return [8, 8, 8, 8, 6, 0, 0];
      case 4:
        return [8, 9, 8, 8, 8, 4, 0];
      default:
        return [8, 8, 8, 8, 8, 0, 0];
    }
  }

  Future<void> _seedTimesheets(Transaction txn) async {
    final historyStart = firstDayOfMonth(DateTime(today.year, today.month - 2));
    final thisMonth = firstDayOfMonth(today);
    final currentWeek = startOfWeek(today);
    var n = 0;
    for (final employee in _seeded.values) {
      if (!employee.active) continue;
      final weeks = _mondays(historyStart, currentWeek).toList();
      for (final week in weeks) {
        n++;
        // Salaried staff only log time for the current month.
        if (employee.payType == PayType.salaried &&
            (week.isBefore(thisMonth) || employee.departmentId != _deptIds['ENG'])) {
          continue;
        }
        String status;
        if (week.isBefore(thisMonth)) {
          status = 'approved';
        } else if (week == currentWeek) {
          status = 'draft';
        } else {
          status = const ['submitted', 'approved', 'submitted', 'rejected'][n % 4];
        }
        final hours = employee.payType == PayType.salaried
            ? [8.0, 8.0, 8.0, 8.0, 8.0, 0.0, 0.0]
            : _weekHours(n);
        await txn.insert('timesheets', {
          'employee_id': employee.id,
          'week_start': toIsoDate(week),
          for (var i = 0; i < 7; i++) 'd$i': hours[i],
          'status': status,
          'rejection_reason':
              status == 'rejected' ? 'Missing hours for Friday shift' : null,
          'submitted_at': status == 'draft'
              ? null
              : week.add(const Duration(days: 5, hours: 17)).toIso8601String(),
        });
      }
    }
  }

  Future<void> _seedPayRuns(Transaction txn) async {
    for (var back = 2; back >= 0; back--) {
      final start = DateTime(today.year, today.month - back, 1);
      final end = lastDayOfMonth(start);
      final status = back == 0 ? 'draft' : 'paid';
      final runId = await txn.insert('pay_runs', {
        'period_start': toIsoDate(start),
        'period_end': toIsoDate(end),
        'pay_date': toIsoDate(end),
        'status': status,
        'created_at': DateTime(end.year, end.month, end.day - 5, 9)
            .toIso8601String(),
      });
      if (status == 'draft') continue;

      for (final employee in _seeded.values) {
        if (!employee.active || employee.hireDate.isAfter(end)) continue;
        final rows = await txn.rawQuery(
          'SELECT d0 + d1 + d2 + d3 + d4 + d5 + d6 AS total FROM timesheets '
          "WHERE employee_id = ? AND status = 'approved' "
          'AND week_start BETWEEN ? AND ?',
          [employee.id, toIsoDate(start), toIsoDate(end)],
        );
        final weekly = rows.map((r) => (r['total'] as num).toDouble());
        final result = _calc.calculate(employee, weeklyHours: weekly);
        await txn.insert('payslips', {
          'pay_run_id': runId,
          'employee_id': employee.id,
          'gross': result.gross,
          'regular_hours': result.regularHours,
          'overtime_hours': result.overtimeHours,
          'income_tax': result.incomeTax,
          'social': result.socialContribution,
          'pension': result.pension,
          'other_deductions': result.otherDeductions,
          'net': result.net,
        });
      }
    }
  }

  Future<void> _seedAudit(Transaction txn) async {
    final entries = <(int, String, String, String, String)>[
      (62, 'admin@acme.test', 'CREATE', 'PayRun', 'Pay run created'),
      (60, 'admin@acme.test', 'CALCULATE', 'PayRun', 'Pay run calculated'),
      (58, 'admin@acme.test', 'APPROVE', 'PayRun', 'Pay run approved'),
      (55, 'admin@acme.test', 'MARK_PAID', 'PayRun', 'Pay run marked as paid'),
      (40, 'manager@acme.test', 'APPROVE', 'Timesheet', 'Weekly timesheet approved'),
      (33, 'admin@acme.test', 'UPDATE', 'Employee', 'Updated job title'),
      (31, 'admin@acme.test', 'CREATE', 'PayRun', 'Pay run created'),
      (29, 'admin@acme.test', 'CALCULATE', 'PayRun', 'Pay run calculated'),
      (27, 'admin@acme.test', 'APPROVE', 'PayRun', 'Pay run approved'),
      (25, 'admin@acme.test', 'MARK_PAID', 'PayRun', 'Pay run marked as paid'),
      (12, 'admin@acme.test', 'DEACTIVATE', 'Employee', 'Employee deactivated'),
      (6, 'manager@acme.test', 'REJECT', 'Timesheet',
          'Rejected: Missing hours for Friday shift'),
      (5, 'admin@acme.test', 'CREATE', 'PayRun', 'Pay run created'),
      (2, 'employee@acme.test', 'SUBMIT', 'Timesheet', 'Timesheet submitted'),
      (1, 'admin@acme.test', 'LOGIN', 'User', 'Signed in'),
    ];
    for (final (daysAgo, user, action, entity, details) in entries) {
      await txn.insert('audit_log', {
        'timestamp': today
            .subtract(Duration(days: daysAgo))
            .add(Duration(hours: 9 + daysAgo % 8, minutes: daysAgo * 7 % 60))
            .toIso8601String(),
        'user_email': user,
        'action': action,
        'entity': entity,
        'details': details,
      });
    }
  }
}
