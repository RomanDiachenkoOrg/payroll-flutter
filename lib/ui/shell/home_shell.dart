import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/app_user.dart';
import '../../router/routes.dart';
import '../../state/auth_controller.dart';
import 'nav_destinations.dart';

/// Bottom navigation scaffold shared by all signed-in screens. The set of
/// tabs depends on the user's role.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider);
    if (user == null) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final tabs = destinationsFor(user.role);
    final selected = _selectedIndex(tabs);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        key: const ValueKey('bottom-nav'),
        selectedIndex: selected,
        onDestinationSelected: (index) => context.go(tabs[index].path),
        destinations: [
          for (final tab in tabs)
            NavigationDestination(
              key: ValueKey('nav-${tab.id}'),
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }

  int _selectedIndex(List<NavTab> tabs) {
    for (var i = 0; i < tabs.length; i++) {
      final p = tabs[i].path;
      if (location == p || location.startsWith('$p/')) return i;
    }
    // Secondary screens reached from the "More" tab.
    final moreIndex = tabs.indexWhere((t) => t.path == Routes.more);
    return moreIndex < 0 ? 0 : moreIndex;
  }
}

List<NavTab> destinationsFor(UserRole role) => switch (role) {
      UserRole.admin => adminTabs,
      UserRole.manager => managerTabs,
      UserRole.employee => employeeTabs,
    };
