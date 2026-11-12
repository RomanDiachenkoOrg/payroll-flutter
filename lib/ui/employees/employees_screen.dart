import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/employee.dart';
import '../../data/repositories/employee_repository.dart';
import '../../router/routes.dart';
import '../../state/auth_controller.dart';
import '../../state/employee_providers.dart';
import '../common/async_value_view.dart';
import '../common/empty_view.dart';
import '../common/user_menu_button.dart';
import 'employee_filters.dart';
import 'employee_tile.dart';

class EmployeesScreen extends ConsumerStatefulWidget {
  const EmployeesScreen({super.key});

  @override
  ConsumerState<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends ConsumerState<EmployeesScreen> {
  late final TextEditingController _search;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: ref.read(employeeQueryProvider).search);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref
          .read(employeeQueryProvider.notifier)
          .update((q) => q.copyWith(search: value, page: 0));
    });
  }

  void _setPage(int page) {
    ref.read(employeeQueryProvider.notifier).update((q) => q.copyWith(page: page));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final page = ref.watch(employeePageProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Employees'),
        actions: const [UserMenuButton()],
      ),
      floatingActionButton: user.isAdmin
          ? FloatingActionButton.extended(
              key: const ValueKey('employee-add'),
              onPressed: () => context.go('${Routes.employees}/new'),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Add'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              key: const ValueKey('employee-search'),
              controller: _search,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                labelText: 'Search',
                hintText: 'Name, email or job title',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          _onSearchChanged('');
                          setState(() {});
                        },
                      ),
              ),
            ),
          ),
          const EmployeeFilters(),
          const Divider(height: 1),
          Expanded(
            child: AsyncValueView<Paged<Employee>>(
              value: page,
              onRetry: () => ref.invalidate(employeePageProvider),
              data: (result) {
                if (result.items.isEmpty) {
                  return const EmptyView(
                    message: 'No employees match your filters.',
                    icon: Icons.person_search_outlined,
                  );
                }
                return Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        key: const ValueKey('employee-list'),
                        itemCount: result.items.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, indent: 72),
                        itemBuilder: (context, i) {
                          final e = result.items[i];
                          return EmployeeTile(
                            employee: e,
                            onTap: () => context.go(Routes.employee(e.id!)),
                          );
                        },
                      ),
                    ),
                    _Pager(result: result, onPage: _setPage),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.result, required this.onPage});

  final Paged<Employee> result;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 88, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${result.firstIndex}-${result.lastIndex} of ${result.total}',
                  key: const ValueKey('employee-page-info'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              IconButton(
                key: const ValueKey('employee-page-prev'),
                tooltip: 'Previous page',
                onPressed: result.hasPrevious
                    ? () => onPage(result.page - 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                key: const ValueKey('employee-page-next'),
                tooltip: 'Next page',
                onPressed:
                    result.hasNext ? () => onPage(result.page + 1) : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
