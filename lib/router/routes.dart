import '../data/models/app_user.dart';

class Routes {
  Routes._();

  static const login = '/login';
  static const dashboard = '/dashboard';
  static const me = '/me';
  static const employees = '/employees';
  static const timesheets = '/timesheets';
  static const payRuns = '/payruns';
  static const payslips = '/payslips';
  static const myPayslips = '/my-payslips';
  static const reports = '/reports';
  static const more = '/more';
  static const departments = '/departments';
  static const taxSettings = '/settings/tax';
  static const users = '/users';
  static const audit = '/audit';

  static String employee(int id) => '$employees/$id';
  static String employeeEdit(int id) => '$employees/$id/edit';
  static String timesheet(int id) => '$timesheets/$id';
  static String payRun(int id) => '$payRuns/$id';
  static String payslip(int id) => '$payslips/$id';

  static String homeFor(UserRole role) =>
      role == UserRole.employee ? me : dashboard;

  static const _adminOnly = [payRuns, departments, taxSettings, users, audit];
  static const _staffOnly = [dashboard, employees, reports];
  static const _employeeOnly = [me, myPayslips];

  /// Coarse role based route guard. Screens apply finer checks themselves
  /// (e.g. managers only see their own department's timesheets).
  static bool isAllowed(UserRole role, String path) {
    bool under(String prefix) => path == prefix || path.startsWith('$prefix/');
    switch (role) {
      case UserRole.admin:
        return !_employeeOnly.any(under);
      case UserRole.manager:
        return !_adminOnly.any(under) && !_employeeOnly.any(under);
      case UserRole.employee:
        return !_adminOnly.any(under) && !_staffOnly.any(under);
    }
  }
}
