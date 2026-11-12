import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/auth_controller.dart';
import '../../state/employee_providers.dart';
import '../common/async_value_view.dart';
import '../common/empty_view.dart';
import '../common/user_menu_button.dart';
import 'employee_detail_view.dart';

/// Self-service profile for users with the Employee role.
class MyProfileScreen extends ConsumerWidget {
  const MyProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final employeeId = user.employeeId;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My profile'),
        actions: const [UserMenuButton()],
      ),
      body: employeeId == null
          ? const EmptyView(message: 'Your account is not linked to an employee record.')
          : AsyncValueView(
              value: ref.watch(employeeProvider(employeeId)),
              data: (e) => e == null
                  ? const EmptyView(message: 'Employee record not found.')
                  : EmployeeDetailView(employee: e),
            ),
    );
  }
}
