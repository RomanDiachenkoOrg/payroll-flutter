class Department {
  const Department({
    this.id,
    required this.name,
    required this.code,
    this.costCenter = '',
    this.activeEmployees = 0,
  });

  final int? id;
  final String name;
  final String code;
  final String costCenter;

  /// Number of active employees; populated by list queries only.
  final int activeEmployees;

  factory Department.fromMap(Map<String, Object?> map) => Department(
        id: map['id'] as int?,
        name: map['name'] as String,
        code: map['code'] as String,
        costCenter: (map['cost_center'] as String?) ?? '',
        activeEmployees: (map['active_employees'] as int?) ?? 0,
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'code': code,
        'cost_center': costCenter,
      };

  Department copyWith({String? name, String? code, String? costCenter}) =>
      Department(
        id: id,
        name: name ?? this.name,
        code: code ?? this.code,
        costCenter: costCenter ?? this.costCenter,
        activeEmployees: activeEmployees,
      );
}
