enum TimesheetStatus {
  draft('Draft'),
  submitted('Submitted'),
  approved('Approved'),
  rejected('Rejected');

  const TimesheetStatus(this.label);
  final String label;

  static TimesheetStatus parse(String value) =>
      TimesheetStatus.values.firstWhere((e) => e.name == value);

  bool get isEditable =>
      this == TimesheetStatus.draft || this == TimesheetStatus.rejected;
}

class Timesheet {
  const Timesheet({
    this.id,
    required this.employeeId,
    required this.weekStart,
    required this.hours,
    this.status = TimesheetStatus.draft,
    this.rejectionReason,
    this.submittedAt,
    this.employeeName,
    this.departmentId,
  });

  final int? id;
  final int employeeId;

  /// Monday of the week.
  final DateTime weekStart;

  /// Hours per day, Monday first (always 7 values).
  final List<double> hours;
  final TimesheetStatus status;
  final String? rejectionReason;
  final DateTime? submittedAt;
  final String? employeeName;
  final int? departmentId;

  double get totalHours => hours.fold(0, (sum, h) => sum + h);

  factory Timesheet.fromMap(Map<String, Object?> map) => Timesheet(
        id: map['id'] as int?,
        employeeId: map['employee_id'] as int,
        weekStart: DateTime.parse(map['week_start'] as String),
        hours: [
          for (var i = 0; i < 7; i++) (map['d$i'] as num).toDouble(),
        ],
        status: TimesheetStatus.parse(map['status'] as String),
        rejectionReason: map['rejection_reason'] as String?,
        submittedAt: map['submitted_at'] == null
            ? null
            : DateTime.parse(map['submitted_at'] as String),
        employeeName: map['employee_name'] as String?,
        departmentId: map['department_id'] as int?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'employee_id': employeeId,
        'week_start': weekStart.toIso8601String().substring(0, 10),
        for (var i = 0; i < 7; i++) 'd$i': hours[i],
        'status': status.name,
        'rejection_reason': rejectionReason,
        'submitted_at': submittedAt?.toIso8601String(),
      };

  Timesheet copyWith({
    List<double>? hours,
    TimesheetStatus? status,
    String? rejectionReason,
    bool clearRejection = false,
    DateTime? submittedAt,
    DateTime? weekStart,
  }) =>
      Timesheet(
        id: id,
        employeeId: employeeId,
        weekStart: weekStart ?? this.weekStart,
        hours: hours ?? this.hours,
        status: status ?? this.status,
        rejectionReason:
            clearRejection ? null : (rejectionReason ?? this.rejectionReason),
        submittedAt: submittedAt ?? this.submittedAt,
        employeeName: employeeName,
        departmentId: departmentId,
      );
}
