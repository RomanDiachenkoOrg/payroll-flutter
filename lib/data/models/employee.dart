enum PayType {
  salaried('Salaried'),
  hourly('Hourly');

  const PayType(this.label);
  final String label;

  static PayType parse(String value) =>
      PayType.values.firstWhere((e) => e.name == value);
}

class Employee {
  const Employee({
    this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.departmentId,
    required this.jobTitle,
    required this.payType,
    this.annualSalary = 0,
    this.hourlyRate = 0,
    required this.hireDate,
    this.active = true,
    this.pensionOptIn = false,
    this.otherDeductions = 0,
    this.departmentName,
  });

  final int? id;
  final String firstName;
  final String lastName;
  final String email;
  final int departmentId;
  final String jobTitle;
  final PayType payType;
  final double annualSalary;
  final double hourlyRate;
  final DateTime hireDate;
  final bool active;
  final bool pensionOptIn;

  /// Fixed monthly deductions (health insurance, union dues...).
  final double otherDeductions;
  final String? departmentName;

  String get fullName => '$firstName $lastName';

  String get initials =>
      '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}';

  factory Employee.fromMap(Map<String, Object?> map) => Employee(
        id: map['id'] as int?,
        firstName: map['first_name'] as String,
        lastName: map['last_name'] as String,
        email: map['email'] as String,
        departmentId: map['department_id'] as int,
        jobTitle: map['job_title'] as String,
        payType: PayType.parse(map['pay_type'] as String),
        annualSalary: (map['annual_salary'] as num?)?.toDouble() ?? 0,
        hourlyRate: (map['hourly_rate'] as num?)?.toDouble() ?? 0,
        hireDate: DateTime.parse(map['hire_date'] as String),
        active: (map['active'] as int) == 1,
        pensionOptIn: (map['pension_opt_in'] as int) == 1,
        otherDeductions: (map['other_deductions'] as num?)?.toDouble() ?? 0,
        departmentName: map['department_name'] as String?,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'first_name': firstName,
        'last_name': lastName,
        'email': email.toLowerCase(),
        'department_id': departmentId,
        'job_title': jobTitle,
        'pay_type': payType.name,
        'annual_salary': annualSalary,
        'hourly_rate': hourlyRate,
        'hire_date': hireDate.toIso8601String().substring(0, 10),
        'active': active ? 1 : 0,
        'pension_opt_in': pensionOptIn ? 1 : 0,
        'other_deductions': otherDeductions,
      };

  Employee copyWith({
    int? id,
    String? firstName,
    String? lastName,
    String? email,
    int? departmentId,
    String? jobTitle,
    PayType? payType,
    double? annualSalary,
    double? hourlyRate,
    DateTime? hireDate,
    bool? active,
    bool? pensionOptIn,
    double? otherDeductions,
  }) =>
      Employee(
        id: id ?? this.id,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        email: email ?? this.email,
        departmentId: departmentId ?? this.departmentId,
        jobTitle: jobTitle ?? this.jobTitle,
        payType: payType ?? this.payType,
        annualSalary: annualSalary ?? this.annualSalary,
        hourlyRate: hourlyRate ?? this.hourlyRate,
        hireDate: hireDate ?? this.hireDate,
        active: active ?? this.active,
        pensionOptIn: pensionOptIn ?? this.pensionOptIn,
        otherDeductions: otherDeductions ?? this.otherDeductions,
        departmentName: departmentName,
      );
}
