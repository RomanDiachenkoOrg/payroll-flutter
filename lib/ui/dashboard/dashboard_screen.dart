import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../router/routes.dart';
import '../../state/auth_controller.dart';
import '../../state/dashboard_provider.dart';
import '../common/async_value_view.dart';
import '../common/status_chip.dart';
import '../common/user_menu_button.dart';
import 'payroll_bar_chart.dart';
import 'stat_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final data = ref.watch(dashboardProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: const [UserMenuButton()],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(dashboardProvider.future),
        child: AsyncValueView(
          value: data,
          onRetry: () => ref.invalidate(dashboardProvider),
          data: (d) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Welcome back, ${user.displayName.split(' ').first}',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.45,
                children: [
                  StatCard(
                    key: const ValueKey('stat-headcount'),
                    icon: Icons.people_alt_outlined,
                    label: 'Headcount',
                    value: '${d.headcount}',
                    caption: 'Active employees',
                    onTap: () => context.go(Routes.employees),
                  ),
                  StatCard(
                    key: const ValueKey('stat-last-payroll'),
                    icon: Icons.payments_outlined,
                    label: 'Last payroll',
                    value: d.lastPayroll == null
                        ? '-'
                        : formatUsd(d.lastPayroll!.totalGross),
                    caption: d.lastPayroll == null
                        ? 'No paid runs yet'
                        : formatMonth(d.lastPayroll!.periodStart),
                  ),
                  StatCard(
                    key: const ValueKey('stat-pending-timesheets'),
                    icon: Icons.pending_actions_outlined,
                    label: 'Pending timesheets',
                    value: '${d.pendingTimesheets}',
                    caption: user.isManager ? 'In your department' : 'Awaiting review',
                    onTap: () => context.go(Routes.timesheets),
                  ),
                  StatCard(
                    key: const ValueKey('stat-next-pay-date'),
                    icon: Icons.event_outlined,
                    label: 'Next pay date',
                    value: d.nextPayDate == null
                        ? '-'
                        : formatDate(d.nextPayDate!).split(',').first,
                    caption: d.nextPayDate == null
                        ? 'No open pay run'
                        : '${d.nextPayDate!.difference(dateOnly(DateTime.now())).inDays} days left',
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Gross payroll by run',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: PayrollBarChart(runs: d.recentRuns),
                ),
              ),
              const SizedBox(height: 24),
              Text('Recent pay runs',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    for (final run in d.recentRuns.reversed)
                      ListTile(
                        title: Text(formatMonth(run.periodStart)),
                        subtitle: Text('${run.employeeCount} payslips'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(formatUsd(run.totalGross)),
                            const SizedBox(height: 4),
                            StatusChip.payRun(run.status),
                          ],
                        ),
                        onTap: user.isAdmin
                            ? () => context.go(Routes.payRun(run.id!))
                            : null,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
