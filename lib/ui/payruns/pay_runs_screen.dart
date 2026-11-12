import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/models/pay_run.dart';
import '../../router/routes.dart';
import '../../state/payroll_providers.dart';
import '../common/async_value_view.dart';
import '../common/empty_view.dart';
import '../common/status_chip.dart';
import '../common/user_menu_button.dart';
import 'create_pay_run_dialog.dart';

class PayRunsScreen extends ConsumerWidget {
  const PayRunsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runs = ref.watch(payRunsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pay runs'),
        actions: const [UserMenuButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('payrun-add'),
        onPressed: () async {
          final id = await showCreatePayRunDialog(context, ref);
          if (id != null && context.mounted) context.go(Routes.payRun(id));
        },
        icon: const Icon(Icons.add),
        label: const Text('New pay run'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(payRunsProvider.future),
        child: AsyncValueView<List<PayRun>>(
          value: runs,
          onRetry: () => ref.invalidate(payRunsProvider),
          data: (items) => items.isEmpty
              ? ListView(children: const [EmptyView(message: 'No pay runs yet.')])
              : ListView.builder(
                  key: const ValueKey('payrun-list'),
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final run = items[i];
                    return Card(
                      key: ValueKey('payrun-${run.id}'),
                      child: ListTile(
                        leading: Icon(run.isLocked
                            ? Icons.lock_outline
                            : Icons.edit_calendar_outlined),
                        title: Text(formatMonth(run.periodStart)),
                        subtitle: Text(
                          '${formatDate(run.periodStart)} - ${formatDate(run.periodEnd)}\n'
                          'Pay date ${formatDate(run.payDate)} · ${run.employeeCount} employees',
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            StatusChip.payRun(run.status),
                            const SizedBox(height: 6),
                            Text(run.totalGross == 0 ? '-' : formatUsd(run.totalGross)),
                          ],
                        ),
                        onTap: () => context.go(Routes.payRun(run.id!)),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
