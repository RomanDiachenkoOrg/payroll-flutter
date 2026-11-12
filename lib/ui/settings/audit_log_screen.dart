import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../data/models/audit_entry.dart';
import '../../state/admin_providers.dart';
import '../common/async_value_view.dart';
import '../common/empty_view.dart';

class AuditLogScreen extends ConsumerStatefulWidget {
  const AuditLogScreen({super.key});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _apply({String? action, bool clearAction = false}) {
    final current = ref.read(auditFilterProvider);
    ref.read(auditFilterProvider.notifier).state = AuditFilter(
      action: clearAction ? null : (action ?? current.action),
      search: _search.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(auditFilterProvider);
    final actions = ref.watch(auditActionsProvider).valueOrNull ?? const [];
    final entries = ref.watch(auditEntriesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Audit log')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('audit-search'),
                    controller: _search,
                    decoration: const InputDecoration(
                      labelText: 'Filter by user or text',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _apply(),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String?>(
                  key: const ValueKey('audit-action'),
                  value: filter.action,
                  hint: const Text('Action'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('All')),
                    for (final a in actions)
                      DropdownMenuItem<String?>(value: a, child: Text(a)),
                  ],
                  onChanged: (v) =>
                      v == null ? _apply(clearAction: true) : _apply(action: v),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: AsyncValueView<List<AuditEntry>>(
              value: entries,
              data: (items) => items.isEmpty
                  ? const EmptyView(message: 'No audit entries match.')
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final e = items[i];
                        return ListTile(
                          dense: true,
                          title: Text('${e.action} · ${e.entity}'
                              '${e.entityId != null ? ' #${e.entityId}' : ''}'),
                          subtitle: Text('${e.userEmail}\n${e.details}'),
                          isThreeLine: true,
                          trailing: Text(formatDateTime(e.timestamp),
                              style: Theme.of(context).textTheme.bodySmall),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
