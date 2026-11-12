import 'package:flutter/material.dart';

/// Quick-fill shortcuts for the demo accounts that ship with the seed data.
class DemoAccountsCard extends StatelessWidget {
  const DemoAccountsCard({super.key, required this.onSelected});

  final ValueChanged<String> onSelected;

  static const accounts = [
    ('admin@acme.test', 'Admin', Icons.admin_panel_settings_outlined),
    ('manager@acme.test', 'Manager', Icons.supervisor_account_outlined),
    ('employee@acme.test', 'Employee', Icons.person_outline),
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text('Demo accounts',
                  style: Theme.of(context).textTheme.titleSmall),
            ),
            for (final (email, role, icon) in accounts)
              ListTile(
                key: ValueKey('demo-$role'),
                dense: true,
                leading: Icon(icon),
                title: Text(email),
                subtitle: Text(role),
                trailing: const Icon(Icons.north_west, size: 16),
                onTap: () => onSelected(email),
              ),
          ],
        ),
      ),
    );
  }
}
