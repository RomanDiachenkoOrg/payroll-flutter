import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_user.dart';
import '../data/models/audit_entry.dart';
import '../data/models/deduction_type.dart';
import 'repository_providers.dart';

final usersProvider = FutureProvider<List<AppUser>>(
    (ref) => ref.watch(userRepositoryProvider).all());

final deductionTypesProvider = FutureProvider<List<DeductionType>>(
    (ref) => ref.watch(settingsRepositoryProvider).deductionTypes());

class AuditFilter {
  const AuditFilter({this.action, this.search = ''});
  final String? action;
  final String search;
}

final auditFilterProvider =
    StateProvider<AuditFilter>((ref) => const AuditFilter());

final auditActionsProvider = FutureProvider<List<String>>(
    (ref) => ref.watch(auditRepositoryProvider).actions());

final auditEntriesProvider = FutureProvider<List<AuditEntry>>((ref) {
  final filter = ref.watch(auditFilterProvider);
  return ref
      .watch(auditRepositoryProvider)
      .list(action: filter.action, search: filter.search);
});
