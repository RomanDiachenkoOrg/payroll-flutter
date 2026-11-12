class SalaryChange {
  const SalaryChange({
    this.id,
    required this.employeeId,
    required this.effectiveDate,
    required this.amount,
    required this.reason,
  });

  final int? id;
  final int employeeId;
  final DateTime effectiveDate;

  /// Annual salary for salaried staff, hourly rate for hourly staff.
  final double amount;
  final String reason;

  factory SalaryChange.fromMap(Map<String, Object?> map) => SalaryChange(
        id: map['id'] as int?,
        employeeId: map['employee_id'] as int,
        effectiveDate: DateTime.parse(map['effective_date'] as String),
        amount: (map['amount'] as num).toDouble(),
        reason: map['reason'] as String,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'employee_id': employeeId,
        'effective_date': effectiveDate.toIso8601String().substring(0, 10),
        'amount': amount,
        'reason': reason,
      };
}
