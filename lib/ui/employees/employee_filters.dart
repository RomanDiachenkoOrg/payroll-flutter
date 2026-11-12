import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/employee_repository.dart';
import '../../state/employee_providers.dart';

/// Horizontal strip with department, status and sort controls.
class EmployeeFilters extends ConsumerWidget {
  const EmployeeFilters({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(employeeQueryProvider);
    final departments = ref.watch(departmentsProvider).valueOrNull ?? const [];
    final notifier = ref.read(employeeQueryProvider.notifier);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          _MenuChip<int?>(
            key: const ValueKey('filter-department'),
            icon: Icons.apartment_outlined,
            label: query.departmentId == null
                ? 'All departments'
                : departments
                        .where((d) => d.id == query.departmentId)
                        .map((d) => d.name)
                        .firstOrNull ??
                    'Department',
            options: [
              const (null, 'All departments'),
              for (final d in departments) (d.id, d.name),
            ],
            onSelected: (id) => notifier.update((q) => id == null
                ? q.copyWith(clearDepartment: true, page: 0)
                : q.copyWith(departmentId: id, page: 0)),
          ),
          const SizedBox(width: 8),
          _MenuChip<EmployeeStatusFilter>(
            key: const ValueKey('filter-status'),
            icon: Icons.toggle_on_outlined,
            label: switch (query.status) {
              EmployeeStatusFilter.all => 'Any status',
              EmployeeStatusFilter.active => 'Active',
              EmployeeStatusFilter.inactive => 'Inactive',
            },
            options: const [
              (EmployeeStatusFilter.active, 'Active'),
              (EmployeeStatusFilter.inactive, 'Inactive'),
              (EmployeeStatusFilter.all, 'Any status'),
            ],
            onSelected: (s) =>
                notifier.update((q) => q.copyWith(status: s, page: 0)),
          ),
          const SizedBox(width: 8),
          _MenuChip<EmployeeSort>(
            key: const ValueKey('filter-sort'),
            icon: Icons.sort,
            label: 'Sort: ${query.sort.label}',
            options: [for (final s in EmployeeSort.values) (s, s.label)],
            onSelected: (s) => notifier.update((q) => q.copyWith(sort: s, page: 0)),
          ),
          IconButton(
            key: const ValueKey('filter-sort-direction'),
            tooltip: query.ascending ? 'Ascending' : 'Descending',
            icon: Icon(query.ascending ? Icons.arrow_upward : Icons.arrow_downward),
            onPressed: () => notifier
                .update((q) => q.copyWith(ascending: !q.ascending, page: 0)),
          ),
        ],
      ),
    );
  }
}

class _MenuChip<T> extends StatelessWidget {
  const _MenuChip({
    super.key,
    required this.icon,
    required this.label,
    required this.options,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      menuChildren: [
        for (final (value, text) in options)
          MenuItemButton(
            onPressed: () => onSelected(value),
            child: Text(text),
          ),
      ],
      builder: (context, controller, child) => ActionChip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}
