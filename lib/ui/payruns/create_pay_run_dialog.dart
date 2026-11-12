import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../data/repositories/pay_run_repository.dart';
import '../../state/audit_logger.dart';
import '../../state/payroll_providers.dart';
import '../../state/repository_providers.dart';
import '../common/confirm_dialog.dart';

/// Lets the admin pick a month and creates a draft pay run for it.
/// Returns the new pay run id.
Future<int?> showCreatePayRunDialog(BuildContext context, WidgetRef ref) async {
  final month = await showDialog<DateTime>(
    context: context,
    builder: (_) => const _CreatePayRunDialog(),
  );
  if (month == null) return null;
  final start = firstDayOfMonth(month);
  final end = lastDayOfMonth(month);
  try {
    final id = await ref
        .read(payRunRepositoryProvider)
        .create(periodStart: start, periodEnd: end, payDate: end);
    await ref.read(auditLoggerProvider).record('CREATE', 'PayRun',
        id: id, details: 'Pay run ${formatMonth(start)} created');
    ref.invalidate(payRunsProvider);
    return id;
  } on PayRunException catch (e) {
    if (context.mounted) showMessage(context, e.message, error: true);
    return null;
  }
}

class _CreatePayRunDialog extends StatefulWidget {
  const _CreatePayRunDialog();

  @override
  State<_CreatePayRunDialog> createState() => _CreatePayRunDialogState();
}

class _CreatePayRunDialogState extends State<_CreatePayRunDialog> {
  late DateTime _month;
  late final List<DateTime> _options;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _options = [for (var i = -3; i <= 2; i++) DateTime(now.year, now.month + i, 1)];
    _month = DateTime(now.year, now.month + 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New pay run'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<DateTime>(
            key: const ValueKey('payrun-period'),
            value: _month,
            decoration: const InputDecoration(labelText: 'Pay period'),
            items: [
              for (final m in _options)
                DropdownMenuItem(value: m, child: Text(formatMonth(m))),
            ],
            onChanged: (v) => setState(() => _month = v ?? _month),
          ),
          const SizedBox(height: 12),
          Text(
            '${formatDate(firstDayOfMonth(_month))} - ${formatDate(lastDayOfMonth(_month))}\n'
            'Pay date: ${formatDate(lastDayOfMonth(_month))}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('payrun-create'),
          onPressed: () => Navigator.of(context).pop(_month),
          child: const Text('Create'),
        ),
      ],
    );
  }
}
