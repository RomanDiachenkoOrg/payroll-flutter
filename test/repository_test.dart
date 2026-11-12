import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_flutter/data/db/app_database.dart';
import 'package:payroll_flutter/data/models/pay_run.dart';
import 'package:payroll_flutter/data/models/tax_settings.dart';
import 'package:payroll_flutter/data/repositories/department_repository.dart';
import 'package:payroll_flutter/data/repositories/employee_repository.dart';
import 'package:payroll_flutter/data/repositories/pay_run_repository.dart';
import 'package:payroll_flutter/data/repositories/timesheet_repository.dart';
import 'package:payroll_flutter/data/repositories/user_repository.dart';
import 'package:payroll_flutter/domain/payroll_calculator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase database;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
      today: DateTime(2026, 11, 11),
    );
  });

  tearDown(() => database.close());

  test('seed creates departments, employees and pay runs', () async {
    final departments = await DepartmentRepository(database.db).all();
    expect(departments.map((d) => d.name),
        containsAll(['Engineering', 'Finance', 'Sales', 'Operations', 'HR']));

    final employees = EmployeeRepository(database.db);
    final all = await employees
        .query(const EmployeeQuery(status: EmployeeStatusFilter.all, pageSize: 100));
    expect(all.total, 25);
    expect(await employees.headcount(), 22);

    final runs = await PayRunRepository(database.db, TimesheetRepository(database.db)).list();
    expect(runs.where((r) => r.status == PayRunStatus.paid), hasLength(2));
    expect(runs.where((r) => r.status == PayRunStatus.draft), hasLength(1));
  });

  test('demo users can sign in with the demo password', () async {
    final users = UserRepository(database.db);
    final admin = await users.authenticate('admin@acme.test', 'Passw0rd!');
    expect(admin?.isAdmin, isTrue);
    expect(await users.authenticate('admin@acme.test', 'wrong'), isNull);
    expect(await users.authenticate('nobody@acme.test', 'Passw0rd!'), isNull);
  });

  test('employee search and department filter', () async {
    final repo = EmployeeRepository(database.db);
    final result = await repo.query(const EmployeeQuery(search: 'carter'));
    expect(result.items.single.fullName, 'Emily Carter');

    final departments = await DepartmentRepository(database.db).all();
    final hr = departments.firstWhere((d) => d.name == 'HR');
    final hrStaff = await repo.query(EmployeeQuery(departmentId: hr.id));
    expect(hrStaff.items.every((e) => e.departmentId == hr.id), isTrue);
    expect(hrStaff.total, 3);
  });

  test('department with active employees cannot be deleted', () async {
    final repo = DepartmentRepository(database.db);
    final eng = (await repo.all()).firstWhere((d) => d.code == 'ENG');
    await expectLater(
        repo.delete(eng.id!), throwsA(isA<DepartmentInUseException>()));
  });

  test('draft pay run can be calculated and moves through its lifecycle', () async {
    final repo = PayRunRepository(database.db, TimesheetRepository(database.db));
    final draft = (await repo.list()).firstWhere((r) => r.status == PayRunStatus.draft);

    await repo.calculate(draft.id!, const PayrollCalculator(TaxSettings.defaults));
    var run = await repo.byId(draft.id!);
    expect(run!.status, PayRunStatus.calculated);
    expect(run.employeeCount, 22);
    expect(run.totalNet, lessThan(run.totalGross));

    await repo.approve(draft.id!);
    await repo.markPaid(draft.id!);
    run = await repo.byId(draft.id!);
    expect(run!.status, PayRunStatus.paid);
    expect(run.isLocked, isTrue);
  });

  test('overlapping pay runs are rejected', () async {
    final repo = PayRunRepository(database.db, TimesheetRepository(database.db));
    await expectLater(
      repo.create(
        periodStart: DateTime(2026, 11, 1),
        periodEnd: DateTime(2026, 11, 30),
        payDate: DateTime(2026, 11, 30),
      ),
      throwsA(isA<PayRunException>()),
    );
  });
}
