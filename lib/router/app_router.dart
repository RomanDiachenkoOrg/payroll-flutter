import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/app_user.dart';
import '../state/auth_controller.dart';
import '../ui/departments/departments_screen.dart';
import '../ui/employees/employee_detail_screen.dart';
import '../ui/employees/employee_form_screen.dart';
import '../ui/employees/employees_screen.dart';
import '../ui/dashboard/dashboard_screen.dart';
import '../ui/login/login_screen.dart';
import '../ui/payruns/pay_run_detail_screen.dart';
import '../ui/payruns/pay_runs_screen.dart';
import '../ui/payslips/my_payslips_screen.dart';
import '../ui/payslips/payslip_screen.dart';
import '../ui/reports/reports_screen.dart';
import '../ui/settings/audit_log_screen.dart';
import '../ui/settings/more_screen.dart';
import '../ui/settings/tax_settings_screen.dart';
import '../ui/settings/users_screen.dart';
import '../ui/shell/home_shell.dart';
import '../ui/employees/my_profile_screen.dart';
import '../ui/timesheets/timesheet_edit_screen.dart';
import '../ui/timesheets/timesheets_screen.dart';
import 'routes.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _shellKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

/// Bridges Riverpod auth state to go_router's refresh mechanism.
class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(Ref ref) {
    ref.listen<AppUser?>(authControllerProvider, (_, __) => notifyListeners());
  }
}

int _idParam(GoRouterState state, [String name = 'id']) =>
    int.parse(state.pathParameters[name]!);

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.login,
    refreshListenable: refresh,
    redirect: (context, state) {
      final user = ref.read(authControllerProvider);
      final path = state.uri.path;
      final atLogin = path == Routes.login;
      if (user == null) return atLogin ? null : Routes.login;
      if (atLogin) return Routes.homeFor(user.role);
      if (!Routes.isAllowed(user.role, path)) return Routes.homeFor(user.role);
      return null;
    },
    routes: [
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      // A payslip opens over the shell, on the root navigator. go_router asserts that a
      // ShellRoute's direct children use the shell's navigator, so it lives here.
      GoRoute(
        path: '${Routes.payslips}/:id',
        parentNavigatorKey: _rootKey,
        builder: (context, state) => PayslipScreen(payslipId: _idParam(state)),
      ),
      ShellRoute(
        navigatorKey: _shellKey,
        builder: (context, state, child) =>
            HomeShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: Routes.dashboard,
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: Routes.me,
            builder: (context, state) => const MyProfileScreen(),
          ),
          GoRoute(
            path: Routes.employees,
            builder: (context, state) => const EmployeesScreen(),
            routes: [
              GoRoute(
                path: 'new',
                parentNavigatorKey: _rootKey,
                builder: (context, state) => const EmployeeFormScreen(),
              ),
              GoRoute(
                path: ':id',
                builder: (context, state) =>
                    EmployeeDetailScreen(employeeId: _idParam(state)),
                routes: [
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: _rootKey,
                    builder: (context, state) =>
                        EmployeeFormScreen(employeeId: _idParam(state)),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: Routes.timesheets,
            builder: (context, state) => const TimesheetsScreen(),
            routes: [
              GoRoute(
                path: 'new',
                parentNavigatorKey: _rootKey,
                builder: (context, state) => const TimesheetEditScreen(),
              ),
              GoRoute(
                path: ':id',
                parentNavigatorKey: _rootKey,
                builder: (context, state) =>
                    TimesheetEditScreen(timesheetId: _idParam(state)),
              ),
            ],
          ),
          GoRoute(
            path: Routes.payRuns,
            builder: (context, state) => const PayRunsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) =>
                    PayRunDetailScreen(payRunId: _idParam(state)),
              ),
            ],
          ),
          GoRoute(
            path: Routes.myPayslips,
            builder: (context, state) => const MyPayslipsScreen(),
          ),
          GoRoute(
            path: Routes.reports,
            builder: (context, state) => const ReportsScreen(),
          ),
          GoRoute(
            path: Routes.more,
            builder: (context, state) => const MoreScreen(),
          ),
          GoRoute(
            path: Routes.departments,
            builder: (context, state) => const DepartmentsScreen(),
          ),
          GoRoute(
            path: Routes.taxSettings,
            builder: (context, state) => const TaxSettingsScreen(),
          ),
          GoRoute(
            path: Routes.users,
            builder: (context, state) => const UsersScreen(),
          ),
          GoRoute(
            path: Routes.audit,
            builder: (context, state) => const AuditLogScreen(),
          ),
        ],
      ),
    ],
  );
});
