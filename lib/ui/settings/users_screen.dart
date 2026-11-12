import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../data/models/app_user.dart';
import '../../state/admin_providers.dart';
import '../common/async_value_view.dart';

class UsersScreen extends ConsumerWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final users = ref.watch(usersProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: AsyncValueView<List<AppUser>>(
        value: users,
        data: (items) => ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final u = items[i];
            return ListTile(
              key: ValueKey('user-${u.id}'),
              leading: Icon(switch (u.role) {
                UserRole.admin => Icons.admin_panel_settings_outlined,
                UserRole.manager => Icons.supervisor_account_outlined,
                UserRole.employee => Icons.person_outline,
              }),
              title: Text(u.displayName),
              subtitle: Text(u.email),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(u.role.label),
                  Text(
                    u.lastLoginAt == null
                        ? 'Never signed in'
                        : formatDateTime(u.lastLoginAt!),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
