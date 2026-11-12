class Payslip {
  const Payslip({
    this.id,
    required this.payRunId,
    required this.employeeId,
    required this.gross,
    this.regularHours = 0,
    this.overtimeHours = 0,
    required this.incomeTax,
    required this.socialContribution,
    required this.pension,
    required this.otherDeductions,
    required this.net,
    this.employeeName,
    this.departmentName,
    this.periodStart,
    this.periodEnd,
    this.payDate,
    this.payRunStatus,
  });

  final int? id;
  final int payRunId;
  final int employeeId;
  final double gross;
  final double regularHours;
  final double overtimeHours;
  final double incomeTax;
  final double socialContribution;
  final double pension;
  final double otherDeductions;
  final double net;

  final String? employeeName;
  final String? departmentName;
  final DateTime? periodStart;
  final DateTime? periodEnd;
  final DateTime? payDate;
  final String? payRunStatus;

  double get totalDeductions =>
      incomeTax + socialContribution + pension + otherDeductions;

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  factory Payslip.fromMap(Map<String, Object?> map) => Payslip(
        id: map['id'] as int?,
        payRunId: map['pay_run_id'] as int,
        employeeId: map['employee_id'] as int,
        gross: (map['gross'] as num).toDouble(),
        regularHours: (map['regular_hours'] as num?)?.toDouble() ?? 0,
        overtimeHours: (map['overtime_hours'] as num?)?.toDouble() ?? 0,
        incomeTax: (map['income_tax'] as num).toDouble(),
        socialContribution: (map['social'] as num).toDouble(),
        pension: (map['pension'] as num).toDouble(),
        otherDeductions: (map['other_deductions'] as num).toDouble(),
        net: (map['net'] as num).toDouble(),
        employeeName: map['employee_name'] as String?,
        departmentName: map['department_name'] as String?,
        periodStart: _date(map['period_start']),
        periodEnd: _date(map['period_end']),
        payDate: _date(map['pay_date']),
        payRunStatus: map['run_status'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'pay_run_id': payRunId,
        'employee_id': employeeId,
        'gross': gross,
        'regular_hours': regularHours,
        'overtime_hours': overtimeHours,
        'income_tax': incomeTax,
        'social': socialContribution,
        'pension': pension,
        'other_deductions': otherDeductions,
        'net': net,
      };
}
