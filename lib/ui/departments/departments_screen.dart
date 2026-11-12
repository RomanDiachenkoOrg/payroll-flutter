import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/department.dart';
import '../../data/repositories/department_repository.dart';
import '../../state/audit_logger.dart';
import '../../state/employee_providers.dart';
import '../../state/repository_providers.dart';
import '../common/async_value_view.dart';
import '../common/confirm_dialog.dart';
import 'department_form_dialog.dart';

class DepartmentsScreen extends ConsumerWidget {
  const DepartmentsScreen({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, [Department? dept]) async {
    final result = await showDepartmentFormDialog(context, ref, initial: dept);
    if (result == null) return;
    final repo = ref.read(departmentRepositoryProvider);
    final audit = ref.read(auditLoggerProvider);
    if (dept == null) {
      final id = await repo.insert(result);
      await audit.record('CREATE', 'Department', id: id, details: result.name);
    } else {
      await repo.update(result);
      await audit.record('UPDATE', 'Department', id: dept.id, details: result.name);
    }
    ref.invalidate(departmentsProvider);
    if (context.mounted) {
      showMessage(context, dept == null ? 'Department created' : 'Department updated');
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Department dept) async {
    final ok = await confirm(context,
        title: 'Delete ${dept.name}?',
        message: 'This cannot be undone.',
        confirmLabel: 'Delete',
        destructive: true);
    if (!ok) return;
    try {
      await ref.read(departmentRepositoryProvider).delete(dept.id!);
      await ref
          .read(auditLoggerProvider)
          .record('DELETE', 'Department', id: dept.id, details: dept.name);
      ref.invalidate(departmentsProvider);
      if (context.mounted) showMessage(context, 'Department deleted');
    } on DepartmentInUseException catch (e) {
      if (context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            key: const ValueKey('department-delete-error'),
            icon: const Icon(Icons.error_outline),
            title: const Text('Cannot delete department'),
            content: Text(e.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final departments = ref.watch(departmentsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Departments')),
      floatingActionButton: FloatingActionButton(
        key: const ValueKey('department-add'),
        tooltip: 'Add department',
        onPressed: () => _edit(context, ref),
        child: const Icon(Icons.add),
      ),
      body: AsyncValueView<List<Department>>(
        value: departments,
        data: (items) => ListView.separated(
          padding: const EdgeInsets.only(bottom: 88),
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final d = items[i];
            return ListTile(
              key: ValueKey('department-${d.id}'),
              leading: CircleAvatar(child: Text(d.code.length > 3 ? d.code.substring(0, 3) : d.code,
                  style: const TextStyle(fontSize: 12))),
              title: Text(d.name),
              subtitle: Text('${d.costCenter} · ${d.activeEmployees} active employees'),
              onTap: () => _edit(context, ref, d),
              trailing: IconButton(
                key: ValueKey('department-delete-${d.id}'),
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, ref, d),
              ),
            );
          },
        ),
      ),
    );
  }
}
