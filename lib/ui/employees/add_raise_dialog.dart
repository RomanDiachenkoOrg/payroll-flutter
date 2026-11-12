import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/validators.dart';
import '../../data/models/employee.dart';
import '../../data/models/salary_change.dart';
import '../../state/audit_logger.dart';
import '../../state/employee_providers.dart';
import '../../state/repository_providers.dart';
import '../common/confirm_dialog.dart';

Future<void> showAddRaiseDialog(
    BuildContext context, WidgetRef ref, Employee employee) async {
  final change = await showDialog<SalaryChange>(
    context: context,
    builder: (_) => _AddRaiseDialog(employee: employee),
  );
  if (change == null) return;
  await ref.read(employeeRepositoryProvider).addSalaryChange(employee, change);
  await ref.read(auditLoggerProvider).record('RAISE', 'Employee',
      id: employee.id,
      details: '${employee.fullName}: ${formatUsd(change.amount)} (${change.reason})');
  refreshEmployees(ref, employee.id);
  if (context.mounted) showMessage(context, 'Salary updated');
}

class _AddRaiseDialog extends StatefulWidget {
  const _AddRaiseDialog({required this.employee});

  final Employee employee;

  @override
  State<_AddRaiseDialog> createState() => _AddRaiseDialogState();
}

class _AddRaiseDialogState extends State<_AddRaiseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reason = TextEditingController(text: 'Annual review');

  double get _current => widget.employee.payType == PayType.salaried
      ? widget.employee.annualSalary
      : widget.employee.hourlyRate;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(SalaryChange(
      employeeId: widget.employee.id!,
      effectiveDate: DateTime.now(),
      amount: double.parse(_amount.text.trim()),
      reason: _reason.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final salaried = widget.employee.payType == PayType.salaried;
    return AlertDialog(
      title: const Text('Add raise'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Current: ${formatUsd(_current)}${salaried ? '/yr' : '/h'}'),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('raise-amount'),
              controller: _amount,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: salaried ? 'New annual salary' : 'New hourly rate',
                prefixText: r'$ ',
              ),
              validator: (v) {
                final error = Validators.positiveAmount(v, field: 'Amount');
                if (error != null) return error;
                if (double.parse(v!.trim()) <= _current) {
                  return 'Must be higher than the current pay';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const ValueKey('raise-reason'),
              controller: _reason,
              decoration: const InputDecoration(labelText: 'Reason'),
              validator: (v) => Validators.required(v, field: 'Reason'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        FilledButton(
            key: const ValueKey('raise-save'),
            onPressed: _save,
            child: const Text('Save')),
      ],
    );
  }
}
