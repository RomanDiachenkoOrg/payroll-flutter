import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../data/models/employee.dart';

class EmployeeTile extends StatelessWidget {
  const EmployeeTile({super.key, required this.employee, this.onTap});

  final Employee employee;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pay = employee.payType == PayType.salaried
        ? '${formatUsd(employee.annualSalary)}/yr'
        : '${formatUsd(employee.hourlyRate)}/h';
    return ListTile(
      key: ValueKey('employee-${employee.id}'),
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: employee.active
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surfaceContainerHighest,
        child: Text(employee.initials),
      ),
      title: Text(
        employee.fullName,
        style: employee.active
            ? null
            : TextStyle(color: theme.colorScheme.onSurfaceVariant),
      ),
      subtitle: Text(
        '${employee.jobTitle} · ${employee.departmentName ?? ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(pay, style: theme.textTheme.bodySmall),
          if (!employee.active)
            Text('Inactive',
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.error)),
        ],
      ),
    );
  }
}
