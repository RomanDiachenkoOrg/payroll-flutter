import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/employee.dart';
import '../../router/routes.dart';
import '../../state/audit_logger.dart';
import '../../state/employee_providers.dart';
import '../../state/repository_providers.dart';
import '../common/async_value_view.dart';
import '../common/confirm_dialog.dart';
import 'employee_form.dart';

/// Create (no [employeeId]) or edit an employee.
class EmployeeFormScreen extends ConsumerWidget {
  const EmployeeFormScreen({super.key, this.employeeId});

  final int? employeeId;

  bool get isEdit => employeeId != null;

  Future<void> _save(
      BuildContext context, WidgetRef ref, Employee employee) async {
    final repo = ref.read(employeeRepositoryProvider);
    final audit = ref.read(auditLoggerProvider);
    if (isEdit) {
      await repo.update(employee);
      await audit.record('UPDATE', 'Employee',
          id: employee.id, details: 'Updated ${employee.fullName}');
    } else {
      final id = await repo.insert(employee);
      await audit.record('CREATE', 'Employee',
          id: id, details: 'Created ${employee.fullName}');
    }
    refreshEmployees(ref, employee.id);
    if (!context.mounted) return;
    showMessage(context, isEdit ? 'Employee updated' : 'Employee created');
    if (isEdit) {
      context.go(Routes.employee(employee.id!));
    } else {
      context.go(Routes.employees);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final departments = ref.watch(departmentsProvider);
    final existing = isEdit ? ref.watch(employeeProvider(employeeId!)) : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit employee' : 'New employee'),
      ),
      body: AsyncValueView(
        value: departments,
        data: (depts) {
          if (existing == null) {
            return EmployeeForm(
              departments: depts,
              onSubmit: (e) => _save(context, ref, e),
            );
          }
          return AsyncValueView<Employee?>(
            value: existing,
            data: (employee) => employee == null
                ? const Center(child: Text('Employee not found'))
                : EmployeeForm(
                    initial: employee,
                    departments: depts,
                    onSubmit: (e) => _save(context, ref, e),
                  ),
          );
        },
      ),
    );
  }
}
