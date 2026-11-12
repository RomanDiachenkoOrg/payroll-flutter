import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/department.dart';
import '../data/models/employee.dart';
import '../data/models/payslip.dart';
import '../data/models/salary_change.dart';
import '../data/repositories/employee_repository.dart';
import 'repository_providers.dart';

final departmentsProvider = FutureProvider<List<Department>>(
    (ref) => ref.watch(departmentRepositoryProvider).all());

final employeeQueryProvider =
    StateProvider<EmployeeQuery>((ref) => const EmployeeQuery());

final employeePageProvider = FutureProvider<Paged<Employee>>((ref) {
  final query = ref.watch(employeeQueryProvider);
  return ref.watch(employeeRepositoryProvider).query(query);
});

final employeeProvider = FutureProvider.family<Employee?, int>(
    (ref, id) => ref.watch(employeeRepositoryProvider).byId(id));

final salaryHistoryProvider = FutureProvider.family<List<SalaryChange>, int>(
    (ref, id) => ref.watch(employeeRepositoryProvider).salaryHistory(id));

final employeePayslipsProvider = FutureProvider.family<List<Payslip>, int>(
    (ref, id) => ref
        .watch(payRunRepositoryProvider)
        .payslipsForEmployee(id, releasedOnly: true));

final activeEmployeesProvider = FutureProvider<List<Employee>>(
    (ref) => ref.watch(employeeRepositoryProvider).activeEmployees());

/// Invalidates everything that depends on employee data.
void refreshEmployees(WidgetRef ref, [int? id]) {
  ref.invalidate(employeePageProvider);
  ref.invalidate(activeEmployeesProvider);
  ref.invalidate(departmentsProvider);
  if (id != null) {
    ref.invalidate(employeeProvider(id));
    ref.invalidate(salaryHistoryProvider(id));
  }
}
