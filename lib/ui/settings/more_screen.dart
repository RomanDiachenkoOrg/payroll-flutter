import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../router/routes.dart';
import '../../state/auth_controller.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        children: [
          ListTile(
            leading: CircleAvatar(child: Text(user.displayName[0])),
            title: Text(user.displayName),
            subtitle: Text('${user.email} · ${user.role.label}'),
          ),
          const Divider(),
          if (user.isAdmin) ...[
            _link(context, 'more-departments', Icons.apartment_outlined,
                'Departments', Routes.departments),
            _link(context, 'more-reports', Icons.bar_chart_outlined, 'Reports',
                Routes.reports),
            _link(context, 'more-tax', Icons.percent, 'Tax & rates',
                Routes.taxSettings),
            _link(context, 'more-users', Icons.manage_accounts_outlined, 'Users',
                Routes.users),
            _link(context, 'more-audit', Icons.history_edu_outlined, 'Audit log',
                Routes.audit),
            const Divider(),
          ],
          const AboutListTile(
            icon: Icon(Icons.info_outline),
            applicationName: 'Acme Payroll',
            applicationVersion: '1.0.0',
            applicationLegalese: 'Internal payroll & HR tool',
          ),
          ListTile(
            key: const ValueKey('more-logout'),
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
    );
  }

  Widget _link(BuildContext context, String key, IconData icon, String title,
      String route) {
    return ListTile(
      key: ValueKey(key),
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.go(route),
    );
  }
}
