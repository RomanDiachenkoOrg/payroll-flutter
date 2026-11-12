import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/models/pay_run.dart';
import '../../data/models/payslip.dart';
import '../../data/repositories/pay_run_repository.dart';
import '../../domain/exports.dart';
import '../../router/routes.dart';
import '../../state/audit_logger.dart';
import '../../state/dashboard_provider.dart';
import '../../state/payroll_providers.dart';
import '../../state/repository_providers.dart';
import '../common/async_value_view.dart';
import '../common/confirm_dialog.dart';
import '../common/csv_export_sheet.dart';
import '../common/status_chip.dart';

class PayRunDetailScreen extends ConsumerStatefulWidget {
  const PayRunDetailScreen({super.key, required this.payRunId});

  final int payRunId;

  @override
  ConsumerState<PayRunDetailScreen> createState() => _PayRunDetailScreenState();
}

class _PayRunDetailScreenState extends ConsumerState<PayRunDetailScreen> {
  bool _busy = false;

  int get _id => widget.payRunId;

  void _refresh() {
    ref.invalidate(payRunProvider(_id));
    ref.invalidate(payRunPayslipsProvider(_id));
    ref.invalidate(payRunsProvider);
    ref.invalidate(dashboardProvider);
  }

  Future<void> _run(String action, Future<void> Function() body,
      {required String done}) async {
    setState(() => _busy = true);
    try {
      await body();
      await ref.read(auditLoggerProvider).record(action, 'PayRun', id: _id, details: done);
      _refresh();
      if (mounted) showMessage(context, done);
    } on PayRunException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _calculate() async {
    final calculator = await ref.read(calculatorProvider.future);
    await _run(
      'CALCULATE',
      () => ref.read(payRunRepositoryProvider).calculate(_id, calculator),
      done: 'Pay run calculated',
    );
  }

  Future<void> _approve(PayRun run) async {
    final ok = await confirm(context,
        title: 'Approve pay run?',
        message: '${run.employeeCount} payslips totalling '
            '${formatUsd(run.totalNet)} net will be released to employees.',
        confirmLabel: 'Approve');
    if (!ok) return;
    await _run('APPROVE', () => ref.read(payRunRepositoryProvider).approve(_id),
        done: 'Pay run approved');
  }

  Future<void> _markPaid(PayRun run) async {
    final ok = await confirm(context,
        title: 'Mark as paid?',
        message: 'Paid pay runs are locked and can no longer be changed.',
        confirmLabel: 'Mark paid');
    if (!ok) return;
    await _run('MARK_PAID', () => ref.read(payRunRepositoryProvider).markPaid(_id),
        done: 'Pay run marked as paid');
  }

  Future<void> _delete() async {
    final ok = await confirm(context,
        title: 'Delete pay run?',
        message: 'The pay run and its calculated payslips will be removed.',
        confirmLabel: 'Delete',
        destructive: true);
    if (!ok) return;
    try {
      await ref.read(payRunRepositoryProvider).delete(_id);
      await ref.read(auditLoggerProvider).record('DELETE', 'PayRun', id: _id);
      ref.invalidate(payRunsProvider);
      if (mounted) context.go(Routes.payRuns);
    } on PayRunException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(payRunProvider(_id));
    final lines = ref.watch(payRunPayslipsProvider(_id));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go(Routes.payRuns)),
        title: Text(run.valueOrNull == null
            ? 'Pay run'
            : formatMonth(run.valueOrNull!.periodStart)),
        actions: [
          IconButton(
            key: const ValueKey('payrun-export'),
            tooltip: 'Export CSV',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: (lines.valueOrNull?.isEmpty ?? true)
                ? null
                : () => showCsvExport(
                      context,
                      fileName:
                          'payrun-${toIsoDate(run.valueOrNull!.periodStart).substring(0, 7)}.csv',
                      csv: payRunCsv(lines.valueOrNull!),
                    ),
          ),
        ],
      ),
      body: AsyncValueView<PayRun?>(
        value: run,
        data: (r) {
          if (r == null) return const Center(child: Text('Pay run not found'));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Summary(run: r),
              const SizedBox(height: 16),
              _Actions(
                run: r,
                busy: _busy,
                onCalculate: _calculate,
                onApprove: () => _approve(r),
                onMarkPaid: () => _markPaid(r),
                onDelete: _delete,
              ),
              const SizedBox(height: 24),
              Text('Lines', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              AsyncValueView<List<Payslip>>(
                value: lines,
                data: (items) => items.isEmpty
                    ? const Card(
                        child: ListTile(
                          leading: Icon(Icons.info_outline),
                          title: Text('Not calculated yet'),
                          subtitle: Text('Calculate the pay run to generate payslips.'),
                        ),
                      )
                    : Card(
                        child: Column(
                          children: [
                            for (final p in items)
                              ListTile(
                                key: ValueKey('payrun-line-${p.id}'),
                                title: Text(p.employeeName ?? ''),
                                subtitle: Text(
                                    '${p.departmentName} · gross ${formatUsd(p.gross)}'
                                    '${p.overtimeHours > 0 ? ' · ${p.overtimeHours.toStringAsFixed(1)}h OT' : ''}'),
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
        },
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.run});

  final PayRun run;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${formatDate(run.periodStart)} - ${formatDate(run.periodEnd)}',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                StatusChip.payRun(run.status),
              ],
            ),
            const SizedBox(height: 4),
            Text('Pay date ${formatDate(run.payDate)}'),
            const Divider(height: 24),
            Row(
              children: [
                _Figure('Employees', '${run.employeeCount}'),
                _Figure('Gross', formatUsd(run.totalGross)),
                _Figure('Net', formatUsd(run.totalNet)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: theme.textTheme.titleMedium),
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.run,
    required this.busy,
    required this.onCalculate,
    required this.onApprove,
    required this.onMarkPaid,
    required this.onDelete,
  });

  final PayRun run;
  final bool busy;
  final VoidCallback onCalculate;
  final VoidCallback onApprove;
  final VoidCallback onMarkPaid;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final status = run.status;
    final canCalculate = status != PayRunStatus.approved;
    final canDelete =
        status == PayRunStatus.draft || status == PayRunStatus.calculated;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.tonalIcon(
          key: const ValueKey('payrun-calculate'),
          onPressed: busy || !canCalculate ? null : onCalculate,
          icon: const Icon(Icons.calculate_outlined),
          label: Text(status == PayRunStatus.draft ? 'Calculate' : 'Recalculate'),
        ),
        FilledButton.icon(
          key: const ValueKey('payrun-approve'),
          onPressed: busy || status != PayRunStatus.calculated ? null : onApprove,
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Approve'),
        ),
        FilledButton.icon(
          key: const ValueKey('payrun-mark-paid'),
          onPressed: busy || status != PayRunStatus.approved ? null : onMarkPaid,
          icon: const Icon(Icons.price_check),
          label: const Text('Mark paid'),
        ),
        if (canDelete)
          OutlinedButton.icon(
            key: const ValueKey('payrun-delete'),
            onPressed: busy ? null : onDelete,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete'),
          ),
      ],
    );
  }
}
