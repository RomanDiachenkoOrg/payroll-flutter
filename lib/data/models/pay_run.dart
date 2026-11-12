enum PayRunStatus {
  draft('Draft'),
  calculated('Calculated'),
  approved('Approved'),
  paid('Paid');

  const PayRunStatus(this.label);
  final String label;

  static PayRunStatus parse(String value) =>
      PayRunStatus.values.firstWhere((e) => e.name == value);
}

class PayRun {
  const PayRun({
    this.id,
    required this.periodStart,
    required this.periodEnd,
    required this.payDate,
    this.status = PayRunStatus.draft,
    this.totalGross = 0,
    this.totalNet = 0,
    this.employeeCount = 0,
    this.createdAt,
  });

  final int? id;
  final DateTime periodStart;
  final DateTime periodEnd;
  final DateTime payDate;
  final PayRunStatus status;
  final double totalGross;
  final double totalNet;
  final int employeeCount;
  final DateTime? createdAt;

  bool get isLocked => status == PayRunStatus.paid;

  factory PayRun.fromMap(Map<String, Object?> map) => PayRun(
        id: map['id'] as int?,
        periodStart: DateTime.parse(map['period_start'] as String),
        periodEnd: DateTime.parse(map['period_end'] as String),
        payDate: DateTime.parse(map['pay_date'] as String),
        status: PayRunStatus.parse(map['status'] as String),
        totalGross: (map['total_gross'] as num?)?.toDouble() ?? 0,
        totalNet: (map['total_net'] as num?)?.toDouble() ?? 0,
        employeeCount: (map['employee_count'] as int?) ?? 0,
        createdAt: map['created_at'] == null
            ? null
            : DateTime.parse(map['created_at'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'period_start': periodStart.toIso8601String().substring(0, 10),
        'period_end': periodEnd.toIso8601String().substring(0, 10),
        'pay_date': payDate.toIso8601String().substring(0, 10),
        'status': status.name,
        'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      };
}
