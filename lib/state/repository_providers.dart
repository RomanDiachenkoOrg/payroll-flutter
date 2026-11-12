import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/app_database.dart';
import '../data/repositories/audit_repository.dart';
import '../data/repositories/department_repository.dart';
import '../data/repositories/employee_repository.dart';
import '../data/repositories/pay_run_repository.dart';
import '../data/repositories/report_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/timesheet_repository.dart';
import '../data/repositories/user_repository.dart';

/// Overridden in `main()` once the database has been opened.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final departmentRepositoryProvider = Provider(
    (ref) => DepartmentRepository(ref.watch(databaseProvider).db));

final employeeRepositoryProvider =
    Provider((ref) => EmployeeRepository(ref.watch(databaseProvider).db));

final timesheetRepositoryProvider =
    Provider((ref) => TimesheetRepository(ref.watch(databaseProvider).db));

final payRunRepositoryProvider = Provider((ref) => PayRunRepository(
      ref.watch(databaseProvider).db,
      ref.watch(timesheetRepositoryProvider),
    ));

final userRepositoryProvider =
    Provider((ref) => UserRepository(ref.watch(databaseProvider).db));

final auditRepositoryProvider =
    Provider((ref) => AuditRepository(ref.watch(databaseProvider).db));

final settingsRepositoryProvider =
    Provider((ref) => SettingsRepository(ref.watch(databaseProvider).db));

final reportRepositoryProvider =
    Provider((ref) => ReportRepository(ref.watch(databaseProvider).db));
