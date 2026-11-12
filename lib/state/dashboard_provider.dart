import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/pay_run.dart';
import 'repository_providers.dart';
import 'timesheet_providers.dart';

class DashboardData {
  const DashboardData({
    required this.headcount,
    required this.lastPayroll,
    required this.pendingTimesheets,
    required this.nextPayDate,
    required this.recentRuns,
  });

  final int headcount;
  final PayRun? lastPayroll;
  final int pendingTimesheets;
  final DateTime? nextPayDate;
  final List<PayRun> recentRuns;
}

final dashboardProvider = FutureProvider<DashboardData>((ref) async {
  final employees = ref.watch(employeeRepositoryProvider);
  final payRuns = ref.watch(payRunRepositoryProvider);
  final pending = await ref.watch(pendingTimesheetsProvider.future);
  return DashboardData(
    headcount: await employees.headcount(),
    lastPayroll: await payRuns.lastPaid(),
    pendingTimesheets: pending,
    nextPayDate: await payRuns.nextPayDate(),
    recentRuns: await payRuns.recent(),
  );
});
