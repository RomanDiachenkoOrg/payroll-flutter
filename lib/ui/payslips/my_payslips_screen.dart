import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/models/payslip.dart';
import '../../router/routes.dart';
import '../../state/auth_controller.dart';
import '../../state/employee_providers.dart';
import '../common/async_value_view.dart';
import '../common/empty_view.dart';
import '../common/user_menu_button.dart';

class MyPayslipsScreen extends ConsumerWidget {
  const MyPayslipsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final employeeId = user.employeeId;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My payslips'),
        actions: const [UserMenuButton()],
      ),
      body: employeeId == null
          ? const EmptyView(message: 'No employee record linked to your account.')
          : AsyncValueView<List<Payslip>>(
              value: ref.watch(employeePayslipsProvider(employeeId)),
              data: (items) => items.isEmpty
                  ? const EmptyView(message: 'No payslips yet.')
                  : ListView.separated(
                      key: const ValueKey('my-payslips-list'),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final p = items[i];
                        return ListTile(
                          key: ValueKey('payslip-${p.id}'),
                          leading: const Icon(Icons.receipt_long_outlined),
                          title: Text(formatMonth(p.periodStart!)),
                          subtitle: Text(
                              'Gross ${formatUsd(p.gross)} · paid ${formatDate(p.payDate!)}'),
                          trailing: Text(formatUsd(p.net),
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          onTap: () => context.push(Routes.payslip(p.id!)),
                        );
                      },
                    ),
            ),
    );
  }
}
