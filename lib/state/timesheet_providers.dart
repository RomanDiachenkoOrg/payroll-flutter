import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_user.dart';
import '../data/models/timesheet.dart';
import 'auth_controller.dart';
import 'repository_providers.dart';

final timesheetStatusFilterProvider =
    StateProvider<TimesheetStatus?>((ref) => null);

/// Timesheets visible to the current user:
/// admins see everything, managers their department, employees their own.
final timesheetsProvider = FutureProvider<List<Timesheet>>((ref) {
  final user = ref.watch(currentUserProvider);
  final status = ref.watch(timesheetStatusFilterProvider);
  final repo = ref.watch(timesheetRepositoryProvider);
  switch (user.role) {
    case UserRole.admin:
      return repo.list(status: status);
    case UserRole.manager:
      return repo.list(status: status, departmentId: user.departmentId);
    case UserRole.employee:
      return repo.list(status: status, employeeId: user.employeeId ?? -1);
  }
});

final timesheetProvider = FutureProvider.family<Timesheet?, int>(
    (ref, id) => ref.watch(timesheetRepositoryProvider).byId(id));

final pendingTimesheetsProvider = FutureProvider<int>((ref) {
  final user = ref.watch(currentUserProvider);
  return ref.watch(timesheetRepositoryProvider).pendingCount(
      departmentId: user.isManager ? user.departmentId : null);
});
