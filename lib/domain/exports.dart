import '../core/csv.dart';
import '../core/dates.dart';
import '../core/money.dart';
import '../data/models/payslip.dart';
import '../data/repositories/report_repository.dart';

/// CSV for a single payslip: one row per line item.
String payslipCsv(Payslip p) {
  return toCsv(
    ['Item', 'Amount (USD)'],
    [
      ['Employee', p.employeeName ?? ''],
      ['Department', p.departmentName ?? ''],
      ['Period start', p.periodStart == null ? '' : toIsoDate(p.periodStart!)],
      ['Period end', p.periodEnd == null ? '' : toIsoDate(p.periodEnd!)],
      ['Pay date', p.payDate == null ? '' : toIsoDate(p.payDate!)],
      ['Regular hours', p.regularHours.toStringAsFixed(2)],
      ['Overtime hours', p.overtimeHours.toStringAsFixed(2)],
      ['Gross pay', formatAmount(p.gross)],
      ['Income tax', formatAmount(p.incomeTax)],
      ['Social contribution', formatAmount(p.socialContribution)],
      ['Pension', formatAmount(p.pension)],
      ['Other deductions', formatAmount(p.otherDeductions)],
      ['Net pay', formatAmount(p.net)],
    ],
  );
}

/// CSV with all payslip lines of a pay run.
String payRunCsv(List<Payslip> lines) {
  return toCsv(
    [
      'Employee',
      'Department',
      'Regular hours',
      'Overtime hours',
      'Gross',
      'Income tax',
      'Social',
      'Pension',
      'Other',
      'Net',
    ],
    lines.map((p) => [
          p.employeeName,
          p.departmentName,
          p.regularHours.toStringAsFixed(2),
          p.overtimeHours.toStringAsFixed(2),
          formatAmount(p.gross),
          formatAmount(p.incomeTax),
          formatAmount(p.socialContribution),
          formatAmount(p.pension),
          formatAmount(p.otherDeductions),
          formatAmount(p.net),
        ]),
  );
}

/// CSV for the payroll cost by department report.
String departmentCostCsv(List<DepartmentCost> rows) {
  final totalGross = rows.fold<double>(0, (s, r) => s + r.gross);
  final totalSocial = rows.fold<double>(0, (s, r) => s + r.employerSocial);
  final totalNet = rows.fold<double>(0, (s, r) => s + r.net);
  return toCsv(
    ['Department', 'Headcount', 'Gross', 'Employer social', 'Net', 'Total cost'],
    [
      for (final r in rows)
        [
          r.department,
          r.headcount,
          formatAmount(r.gross),
          formatAmount(r.employerSocial),
          formatAmount(r.net),
          formatAmount(r.totalCost),
        ],
      [
        'Total',
        rows.fold<int>(0, (s, r) => s + r.headcount),
        formatAmount(totalGross),
        formatAmount(totalSocial),
        formatAmount(totalNet),
        formatAmount(totalGross + totalSocial),
      ],
    ],
  );
}
