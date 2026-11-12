import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/repositories/report_repository.dart';
import '../../domain/exports.dart';
import '../../state/payroll_providers.dart';
import '../common/async_value_view.dart';
import '../common/csv_export_sheet.dart';
import '../common/user_menu_button.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  Future<void> _pickRange(BuildContext context, WidgetRef ref) async {
    final current = ref.read(reportRangeProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(DateTime.now().year - 3),
      lastDate: DateTime(DateTime.now().year + 1, 12, 31),
      initialDateRange: DateTimeRange(start: current.from, end: current.to),
      helpText: 'Report period',
    );
    if (picked != null) {
      ref.read(reportRangeProvider.notifier).state =
          ReportRange(dateOnly(picked.start), dateOnly(picked.end));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(reportRangeProvider);
    final data = ref.watch(departmentCostProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(
            key: const ValueKey('report-export'),
            tooltip: 'Export CSV',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: data.valueOrNull == null
                ? null
                : () => showCsvExport(
                      context,
                      fileName:
                          'payroll-cost-${toIsoDate(range.from)}-${toIsoDate(range.to)}.csv',
                      csv: departmentCostCsv(data.valueOrNull!),
                    ),
          ),
          const UserMenuButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Payroll cost by department',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text('Approved and paid pay runs within the selected period.'),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('report-range'),
            onPressed: () => _pickRange(context, ref),
            icon: const Icon(Icons.date_range),
            label: Text('${formatDate(range.from)} - ${formatDate(range.to)}'),
          ),
          const SizedBox(height: 16),
          AsyncValueView<List<DepartmentCost>>(
            value: data,
            data: (rows) => _CostTable(rows: rows),
          ),
        ],
      ),
    );
  }
}

class _CostTable extends StatelessWidget {
  const _CostTable({required this.rows});

  final List<DepartmentCost> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = rows.fold<double>(0, (s, r) => s + r.totalCost);
    final maxCost = rows.fold<double>(0, (m, r) => r.totalCost > m ? r.totalCost : m);
    return Card(
      child: Column(
        children: [
          for (final r in rows)
            ListTile(
              key: ValueKey('report-row-${r.department}'),
              title: Text(r.department),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${r.headcount} employees · gross ${formatUsd(r.gross)}'),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: maxCost == 0 ? 0 : r.totalCost / maxCost,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ],
              ),
              trailing: Text(formatUsd(r.totalCost),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          const Divider(height: 1),
          ListTile(
            title: Text('Total employer cost', style: theme.textTheme.titleSmall),
            trailing: Text(formatUsd(total),
                key: const ValueKey('report-total'),
                style: theme.textTheme.titleSmall),
          ),
        ],
      ),
    );
  }
}
