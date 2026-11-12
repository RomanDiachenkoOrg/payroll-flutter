import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/dates.dart';
import '../data/models/pay_run.dart';
import '../data/models/payslip.dart';
import '../data/models/tax_settings.dart';
import '../data/repositories/report_repository.dart';
import '../domain/payroll_calculator.dart';
import 'repository_providers.dart';

final taxSettingsProvider = FutureProvider<TaxSettings>(
    (ref) => ref.watch(settingsRepositoryProvider).loadTaxSettings());

final calculatorProvider = FutureProvider<PayrollCalculator>((ref) async {
  final settings = await ref.watch(taxSettingsProvider.future);
  return PayrollCalculator(settings);
});

final payRunsProvider = FutureProvider<List<PayRun>>(
    (ref) => ref.watch(payRunRepositoryProvider).list());

final payRunProvider = FutureProvider.family<PayRun?, int>(
    (ref, id) => ref.watch(payRunRepositoryProvider).byId(id));

final payRunPayslipsProvider = FutureProvider.family<List<Payslip>, int>(
    (ref, id) => ref.watch(payRunRepositoryProvider).payslipsForRun(id));

final payslipProvider = FutureProvider.family<Payslip?, int>(
    (ref, id) => ref.watch(payRunRepositoryProvider).payslipById(id));

class ReportRange {
  const ReportRange(this.from, this.to);
  final DateTime from;
  final DateTime to;
}

final reportRangeProvider = StateProvider<ReportRange>((ref) {
  final now = DateTime.now();
  return ReportRange(
    DateTime(now.year, now.month - 3, 1),
    lastDayOfMonth(DateTime(now.year, now.month - 1, 1)),
  );
});

final departmentCostProvider = FutureProvider<List<DepartmentCost>>((ref) {
  final range = ref.watch(reportRangeProvider);
  return ref
      .watch(reportRepositoryProvider)
      .costByDepartment(range.from, range.to);
});
