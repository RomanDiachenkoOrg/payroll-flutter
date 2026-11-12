import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/models/payslip.dart';
import '../../domain/exports.dart';
import '../../state/auth_controller.dart';
import '../../state/payroll_providers.dart';
import '../common/async_value_view.dart';
import '../common/csv_export_sheet.dart';
import '../common/empty_view.dart';

class PayslipScreen extends ConsumerStatefulWidget {
  const PayslipScreen({super.key, required this.payslipId});

  final int payslipId;

  @override
  ConsumerState<PayslipScreen> createState() => _PayslipScreenState();
}

class _PayslipScreenState extends ConsumerState<PayslipScreen> {
  bool _printView = false;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final payslip = ref.watch(payslipProvider(widget.payslipId));
    final p = payslip.valueOrNull;
    final allowed = p != null &&
        (user.isAdmin || user.isManager || p.employeeId == user.employeeId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payslip'),
        actions: [
          if (allowed) ...[
            IconButton(
              key: const ValueKey('payslip-print-toggle'),
              tooltip: _printView ? 'Standard view' : 'Print-friendly view',
              icon: Icon(_printView ? Icons.view_agenda_outlined : Icons.print_outlined),
              onPressed: () => setState(() => _printView = !_printView),
            ),
            IconButton(
              key: const ValueKey('payslip-export'),
              tooltip: 'Export CSV',
              icon: const Icon(Icons.file_download_outlined),
              onPressed: () => showCsvExport(
                context,
                fileName:
                    'payslip-${p.employeeName?.toLowerCase().replaceAll(' ', '-')}-${toIsoDate(p.periodStart!).substring(0, 7)}.csv',
                csv: payslipCsv(p),
              ),
            ),
          ],
        ],
      ),
      body: AsyncValueView<Payslip?>(
        value: payslip,
        data: (p) {
          if (p == null || !allowed) {
            return const EmptyView(message: 'Payslip not available.');
          }
          return _printView ? _PrintView(payslip: p) : _StandardView(payslip: p);
        },
      ),
    );
  }
}

class _StandardView extends StatelessWidget {
  const _StandardView({required this.payslip});

  final Payslip payslip;

  @override
  Widget build(BuildContext context) {
    final p = payslip;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.employeeName ?? '', style: theme.textTheme.titleLarge),
                Text(p.departmentName ?? ''),
                const SizedBox(height: 12),
                Text('Net pay', style: theme.textTheme.labelMedium),
                Text(formatUsd(p.net),
                    key: const ValueKey('payslip-net'),
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.bold)),
                Text('${formatMonth(p.periodStart!)} · paid ${formatDate(p.payDate!)}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              if (p.regularHours > 0 || p.overtimeHours > 0) ...[
                _Line('Regular hours', '${p.regularHours.toStringAsFixed(1)} h'),
                _Line('Overtime hours', '${p.overtimeHours.toStringAsFixed(1)} h'),
                const Divider(height: 1),
              ],
              _Line('Gross pay', formatUsd(p.gross), bold: true),
              _Line('Income tax', '- ${formatUsd(p.incomeTax)}'),
              _Line('Social contribution', '- ${formatUsd(p.socialContribution)}'),
              _Line('Pension', '- ${formatUsd(p.pension)}'),
              _Line('Other deductions', '- ${formatUsd(p.otherDeductions)}'),
              const Divider(height: 1),
              _Line('Total deductions', '- ${formatUsd(p.totalDeductions)}'),
              _Line('Net pay', formatUsd(p.net), bold: true),
            ],
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold ? const TextStyle(fontWeight: FontWeight.w600) : null;
    return ListTile(
      dense: true,
      title: Text(label, style: style),
      trailing: Text(value, style: style),
    );
  }
}

/// Plain black-on-white layout suitable for screenshots and printing.
class _PrintView extends StatelessWidget {
  const _PrintView({required this.payslip});

  final Payslip payslip;

  @override
  Widget build(BuildContext context) {
    final p = payslip;
    const text = TextStyle(color: Colors.black, fontSize: 13);
    const bold = TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.bold);
    TableRow row(String a, String b, {bool strong = false}) => TableRow(children: [
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(a, style: strong ? bold : text)),
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(b, textAlign: TextAlign.right, style: strong ? bold : text)),
        ]);
    return Container(
      color: Colors.white,
      child: ListView(
        key: const ValueKey('payslip-print-view'),
        padding: const EdgeInsets.all(24),
        children: [
          const Text('ACME CORPORATION',
              style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
          const Text('Payslip', style: text),
          const SizedBox(height: 16),
          Table(
            columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(2)},
            children: [
              row('Employee', p.employeeName ?? ''),
              row('Department', p.departmentName ?? ''),
              row('Period', '${toIsoDate(p.periodStart!)} to ${toIsoDate(p.periodEnd!)}'),
              row('Pay date', toIsoDate(p.payDate!)),
            ],
          ),
          const Divider(color: Colors.black),
          Table(
            columnWidths: const {0: FlexColumnWidth(3), 1: FlexColumnWidth(2)},
            children: [
              row('Regular hours', p.regularHours.toStringAsFixed(2)),
              row('Overtime hours', p.overtimeHours.toStringAsFixed(2)),
              row('Gross pay', formatAmount(p.gross), strong: true),
              row('Income tax', formatAmount(p.incomeTax)),
              row('Social contribution', formatAmount(p.socialContribution)),
              row('Pension', formatAmount(p.pension)),
              row('Other deductions', formatAmount(p.otherDeductions)),
              row('Net pay (USD)', formatAmount(p.net), strong: true),
            ],
          ),
        ],
      ),
    );
  }
}
