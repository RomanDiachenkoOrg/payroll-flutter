enum UserRole {
  admin('Admin'),
  manager('Manager'),
  employee('Employee');

  const UserRole(this.label);
  final String label;

  static UserRole parse(String value) =>
      UserRole.values.firstWhere((e) => e.name == value);
}

class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    this.employeeId,
    this.departmentId,
    this.lastLoginAt,
  });

  final int id;
  final String email;
  final String displayName;
  final UserRole role;
  final int? employeeId;

  /// Department the user manages (managers) or belongs to.
  final int? departmentId;
  final DateTime? lastLoginAt;

  bool get isAdmin => role == UserRole.admin;
  bool get isManager => role == UserRole.manager;
  bool get canManageTimesheets => isAdmin || isManager;
  bool get canSeeReports => isAdmin || isManager;

  factory AppUser.fromMap(Map<String, Object?> map) => AppUser(
        id: map['id'] as int,
        email: map['email'] as String,
        displayName: map['display_name'] as String,
        role: UserRole.parse(map['role'] as String),
        employeeId: map['employee_id'] as int?,
        departmentId: map['department_id'] as int?,
        lastLoginAt: map['last_login_at'] == null
            ? null
            : DateTime.parse(map['last_login_at'] as String),
      );
}
