import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../router/routes.dart';
import '../../state/audit_logger.dart';
import '../../state/auth_controller.dart';
import '../../state/employee_providers.dart';
import '../../state/repository_providers.dart';
import '../common/async_value_view.dart';
import '../common/confirm_dialog.dart';
import 'employee_detail_view.dart';

class EmployeeDetailScreen extends ConsumerWidget {
  const EmployeeDetailScreen({super.key, required this.employeeId});

  final int employeeId;

  Future<void> _toggleActive(
      BuildContext context, WidgetRef ref, bool currentlyActive, String name) async {
    final ok = await confirm(
      context,
      title: currentlyActive ? 'Deactivate employee?' : 'Reactivate employee?',
      message: currentlyActive
          ? '$name will be excluded from future pay runs and hidden from the '
              'active employee list.'
          : '$name will be included in future pay runs again.',
      confirmLabel: currentlyActive ? 'Deactivate' : 'Reactivate',
      destructive: currentlyActive,
    );
    if (!ok) return;
    await ref
        .read(employeeRepositoryProvider)
        .setActive(employeeId, !currentlyActive);
    await ref.read(auditLoggerProvider).record(
        currentlyActive ? 'DEACTIVATE' : 'REACTIVATE', 'Employee',
        id: employeeId, details: name);
    refreshEmployees(ref, employeeId);
    if (context.mounted) {
      showMessage(context,
          currentlyActive ? '$name deactivated' : '$name reactivated');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final employee = ref.watch(employeeProvider(employeeId));
    final e = employee.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(e?.fullName ?? 'Employee'),
        leading: BackButton(onPressed: () => context.go(Routes.employees)),
        actions: [
          if (user.isAdmin && e != null) ...[
            IconButton(
              key: const ValueKey('employee-edit'),
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.go(Routes.employeeEdit(employeeId)),
            ),
            PopupMenuButton<String>(
              key: const ValueKey('employee-actions'),
              onSelected: (_) =>
                  _toggleActive(context, ref, e.active, e.fullName),
              itemBuilder: (context) => [
                PopupMenuItem(
                  key: const ValueKey('employee-toggle-active'),
                  value: 'toggle',
                  child: Text(e.active ? 'Deactivate' : 'Reactivate'),
                ),
              ],
            ),
          ],
        ],
      ),
      body: AsyncValueView(
        value: employee,
        data: (e) => e == null
            ? const Center(child: Text('Employee not found'))
            : EmployeeDetailView(employee: e, canManagePay: user.isAdmin),
      ),
    );
  }
}
