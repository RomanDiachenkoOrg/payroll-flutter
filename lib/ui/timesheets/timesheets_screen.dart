import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../data/models/timesheet.dart';
import '../../router/routes.dart';
import '../../state/auth_controller.dart';
import '../../state/timesheet_providers.dart';
import '../common/async_value_view.dart';
import '../common/empty_view.dart';
import '../common/status_chip.dart';
import '../common/user_menu_button.dart';

class TimesheetsScreen extends ConsumerWidget {
  const TimesheetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final filter = ref.watch(timesheetStatusFilterProvider);
    final sheets = ref.watch(timesheetsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(user.canManageTimesheets ? 'Timesheets' : 'My timesheets'),
        actions: const [UserMenuButton()],
      ),
      floatingActionButton: user.employeeId == null
          ? null
          : FloatingActionButton.extended(
              key: const ValueKey('timesheet-add'),
              onPressed: () => context.push('${Routes.timesheets}/new'),
              icon: const Icon(Icons.more_time),
              label: const Text('Log week'),
            ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _filterChip(ref, null, 'All', filter),
                for (final s in TimesheetStatus.values)
                  _filterChip(ref, s, s.label, filter),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(timesheetsProvider.future),
              child: AsyncValueView<List<Timesheet>>(
                value: sheets,
                onRetry: () => ref.invalidate(timesheetsProvider),
                data: (items) => items.isEmpty
                    ? ListView(children: const [
                        EmptyView(message: 'No timesheets found.'),
                      ])
                    : ListView.separated(
                        key: const ValueKey('timesheet-list'),
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, i) {
                          final t = items[i];
                          final weekEnd = t.weekStart.add(const Duration(days: 6));
                          return ListTile(
                            key: ValueKey('timesheet-${t.id}'),
                            title: Text(user.employeeId == t.employeeId
                                ? 'Week of ${formatDate(t.weekStart)}'
                                : t.employeeName ?? ''),
                            subtitle: Text(
                                '${formatDate(t.weekStart).split(',').first} - '
                                '${formatDate(weekEnd)} · '
                                '${t.totalHours.toStringAsFixed(1)} h'),
                            trailing: StatusChip.timesheet(t.status),
                            onTap: () => context.push(Routes.timesheet(t.id!)),
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(WidgetRef ref, TimesheetStatus? status, String label,
      TimesheetStatus? selected) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        key: ValueKey('timesheet-filter-${status?.name ?? 'all'}'),
        label: Text(label),
        selected: status == selected,
        onSelected: (_) =>
            ref.read(timesheetStatusFilterProvider.notifier).state = status,
      ),
    );
  }
}
