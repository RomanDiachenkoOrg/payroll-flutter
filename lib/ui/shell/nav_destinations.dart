import 'package:flutter/material.dart';

import '../../router/routes.dart';

class NavTab {
  const NavTab(this.id, this.label, this.path, this.icon, this.selectedIcon);

  final String id;
  final String label;
  final String path;
  final IconData icon;
  final IconData selectedIcon;
}

const _dashboard = NavTab('dashboard', 'Dashboard', Routes.dashboard,
    Icons.space_dashboard_outlined, Icons.space_dashboard);
const _employees = NavTab('employees', 'Employees', Routes.employees,
    Icons.people_outline, Icons.people);
const _timesheets = NavTab('timesheets', 'Timesheets', Routes.timesheets,
    Icons.schedule_outlined, Icons.schedule);
const _payRuns = NavTab('payruns', 'Pay runs', Routes.payRuns,
    Icons.payments_outlined, Icons.payments);
const _reports = NavTab('reports', 'Reports', Routes.reports,
    Icons.bar_chart_outlined, Icons.bar_chart);
const _more =
    NavTab('more', 'More', Routes.more, Icons.menu_outlined, Icons.menu);
const _me =
    NavTab('me', 'Profile', Routes.me, Icons.badge_outlined, Icons.badge);
const _myPayslips = NavTab('payslips', 'Payslips', Routes.myPayslips,
    Icons.receipt_long_outlined, Icons.receipt_long);

const adminTabs = [_dashboard, _employees, _timesheets, _payRuns, _more];
const managerTabs = [_dashboard, _employees, _timesheets, _reports, _more];
const employeeTabs = [_me, _timesheets, _myPayslips, _more];
