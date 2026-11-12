import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/models/employee.dart';
import '../../router/routes.dart';
import '../../state/employee_providers.dart';
import '../common/async_value_view.dart';
import 'add_raise_dialog.dart';

/// Profile, salary history and payslips of one employee. Shared by the
/// staff-facing detail screen and the employee's own profile tab.
class EmployeeDetailView extends ConsumerWidget {
  const EmployeeDetailView({
    super.key,
    required this.employee,
    this.canManagePay = false,
  });

  final Employee employee;
  final bool canManagePay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = employee.id!;
    final history = ref.watch(salaryHistoryProvider(id));
    final payslips = ref.watch(employeePayslipsProvider(id));
    final theme = Theme.of(context);
    final e = employee;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            CircleAvatar(radius: 28, child: Text(e.initials)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.fullName, style: theme.textTheme.titleLarge),
                  Text('${e.jobTitle} · ${e.departmentName ?? ''}'),
                  const SizedBox(height: 4),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(e.active ? 'Active' : 'Inactive'),
                    avatar: Icon(
                      e.active ? Icons.check_circle : Icons.block,
                      size: 16,
                      color: e.active ? Colors.green : theme.colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              _InfoRow('Email', e.email),
              _InfoRow('Hire date', formatDate(e.hireDate)),
              _InfoRow('Pay type', e.payType.label),
              _InfoRow(
                e.payType == PayType.salaried ? 'Annual salary' : 'Hourly rate',
                formatUsd(e.payType == PayType.salaried
                    ? e.annualSalary
                    : e.hourlyRate),
              ),
              _InfoRow('Pension scheme', e.pensionOptIn ? 'Opted in' : 'Not enrolled'),
              _InfoRow('Other deductions', '${formatUsd(e.otherDeductions)} / month'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
                child: Text('Salary history', style: theme.textTheme.titleMedium)),
            if (canManagePay && e.active)
              TextButton.icon(
                key: const ValueKey('employee-add-raise'),
                onPressed: () => showAddRaiseDialog(context, ref, e),
                icon: const Icon(Icons.trending_up),
                label: const Text('Add raise'),
              ),
          ],
        ),
        AsyncValueView(
          value: history,
          data: (items) => Card(
            child: Column(
              children: [
                if (items.isEmpty)
                  const ListTile(title: Text('No salary history')),
                for (final h in items)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.history),
                    title: Text(e.payType == PayType.salaried
                        ? '${formatUsd(h.amount)}/yr'
                        : '${formatUsd(h.amount)}/h'),
                    subtitle: Text(h.reason),
                    trailing: Text(formatDate(h.effectiveDate)),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('Payslips', style: theme.textTheme.titleMedium),
        AsyncValueView(
          value: payslips,
          data: (items) => Card(
            child: Column(
              children: [
                if (items.isEmpty)
                  const ListTile(title: Text('No payslips yet')),
                for (final p in items)
                  ListTile(
                    key: ValueKey('payslip-${p.id}'),
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: Text(formatMonth(p.periodStart!)),
                    subtitle: Text('Paid ${formatDate(p.payDate!)}'),
                    trailing: Text(formatUsd(p.net),
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () => context.push(Routes.payslip(p.id!)),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      title: Text(label,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      trailing: Text(value, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}
