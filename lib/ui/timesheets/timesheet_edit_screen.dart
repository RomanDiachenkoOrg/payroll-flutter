import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dates.dart';
import '../../core/validators.dart';
import '../../data/models/app_user.dart';
import '../../data/models/timesheet.dart';
import '../../data/repositories/timesheet_repository.dart';
import '../../state/audit_logger.dart';
import '../../state/auth_controller.dart';
import '../../state/repository_providers.dart';
import '../../state/timesheet_providers.dart';
import '../common/async_value_view.dart';
import '../common/confirm_dialog.dart';
import '../common/status_chip.dart';
import 'reject_dialog.dart';

class TimesheetEditScreen extends ConsumerWidget {
  const TimesheetEditScreen({super.key, this.timesheetId});

  final int? timesheetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (timesheetId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('New timesheet')),
        body: _TimesheetForm(
          user: user,
          initial: Timesheet(
            employeeId: user.employeeId ?? -1,
            weekStart: startOfWeek(DateTime.now()),
            hours: const [8, 8, 8, 8, 8, 0, 0],
          ),
        ),
      );
    }
    final sheet = ref.watch(timesheetProvider(timesheetId!));
    return Scaffold(
      appBar: AppBar(title: Text(sheet.valueOrNull?.employeeName ?? 'Timesheet')),
      body: AsyncValueView<Timesheet?>(
        value: sheet,
        data: (t) => t == null
            ? const Center(child: Text('Timesheet not found'))
            : _TimesheetForm(key: ValueKey(t.status), user: user, initial: t),
      ),
    );
  }
}

class _TimesheetForm extends ConsumerStatefulWidget {
  const _TimesheetForm({super.key, required this.user, required this.initial});

  final AppUser user;
  final Timesheet initial;

  @override
  ConsumerState<_TimesheetForm> createState() => _TimesheetFormState();
}

class _TimesheetFormState extends ConsumerState<_TimesheetForm> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _weekStart;
  late final List<TextEditingController> _hours;
  bool _busy = false;

  Timesheet get _sheet => widget.initial;
  bool get _isOwner => _sheet.employeeId == widget.user.employeeId;
  bool get _editable => _isOwner && _sheet.status.isEditable;

  bool get _canReview {
    final u = widget.user;
    if (_sheet.status != TimesheetStatus.submitted || _isOwner) return false;
    if (u.isAdmin) return true;
    return u.isManager && _sheet.departmentId == u.departmentId;
  }

  @override
  void initState() {
    super.initState();
    _weekStart = _sheet.weekStart;
    _hours = [
      for (final h in _sheet.hours)
        TextEditingController(text: h == h.roundToDouble() ? h.toStringAsFixed(0) : '$h'),
    ];
  }

  @override
  void dispose() {
    for (final c in _hours) {
      c.dispose();
    }
    super.dispose();
  }

  double get _total => _hours.fold(
      0, (sum, c) => sum + (double.tryParse(c.text.trim()) ?? 0));

  List<double> get _values =>
      [for (final c in _hours) double.tryParse(c.text.trim()) ?? 0];

  void _refresh() {
    ref.invalidate(timesheetsProvider);
    ref.invalidate(pendingTimesheetsProvider);
    if (_sheet.id != null) ref.invalidate(timesheetProvider(_sheet.id!));
  }

  Future<void> _pickWeek() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _weekStart,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime.now().add(const Duration(days: 7)),
      helpText: 'Any day in the week',
    );
    if (picked != null) setState(() => _weekStart = startOfWeek(picked));
  }

  Future<void> _save({required bool submit}) async {
    if (!_formKey.currentState!.validate()) return;
    if (submit && _total == 0) {
      showMessage(context, 'Enter at least one hour before submitting.', error: true);
      return;
    }
    setState(() => _busy = true);
    final repo = ref.read(timesheetRepositoryProvider);
    try {
      final id = await repo.save(_sheet.copyWith(
        weekStart: _weekStart,
        hours: _values,
        status: TimesheetStatus.draft,
        clearRejection: true,
      ));
      if (submit) {
        await repo.submit(id);
        await ref.read(auditLoggerProvider).record('SUBMIT', 'Timesheet',
            id: id, details: 'Week of ${toIsoDate(_weekStart)}');
      }
      _refresh();
      if (!mounted) return;
      showMessage(context, submit ? 'Timesheet submitted' : 'Draft saved');
      context.pop();
    } on TimesheetConflictException catch (e) {
      if (mounted) showMessage(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve() async {
    final ok = await confirm(context,
        title: 'Approve timesheet?',
        message:
            '${_sheet.employeeName} · ${_sheet.totalHours.toStringAsFixed(1)} hours '
            'for the week of ${formatDate(_sheet.weekStart)}.',
        confirmLabel: 'Approve');
    if (!ok) return;
    await ref.read(timesheetRepositoryProvider).approve(_sheet.id!);
    await ref.read(auditLoggerProvider).record('APPROVE', 'Timesheet',
        id: _sheet.id, details: '${_sheet.employeeName}, week of ${toIsoDate(_sheet.weekStart)}');
    _refresh();
    if (mounted) {
      showMessage(context, 'Timesheet approved');
      context.pop();
    }
  }

  Future<void> _reject() async {
    final reason = await showRejectDialog(context);
    if (reason == null) return;
    await ref.read(timesheetRepositoryProvider).reject(_sheet.id!, reason);
    await ref.read(auditLoggerProvider).record('REJECT', 'Timesheet',
        id: _sheet.id, details: 'Rejected: $reason');
    _refresh();
    if (mounted) {
      showMessage(context, 'Timesheet rejected');
      context.pop();
    }
  }

  Future<void> _delete() async {
    final ok = await confirm(context,
        title: 'Delete draft?',
        message: 'This draft timesheet will be removed.',
        confirmLabel: 'Delete',
        destructive: true);
    if (!ok) return;
    await ref.read(timesheetRepositoryProvider).delete(_sheet.id!);
    _refresh();
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      onChanged: () => setState(() {}),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Week of ${formatDate(_weekStart)}',
                    style: theme.textTheme.titleMedium),
              ),
              StatusChip.timesheet(_sheet.status),
            ],
          ),
          if (_editable && _sheet.id == null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('timesheet-week'),
                onPressed: _pickWeek,
                icon: const Icon(Icons.date_range),
                label: const Text('Change week'),
              ),
            ),
          if (_sheet.status == TimesheetStatus.rejected &&
              _sheet.rejectionReason != null) ...[
            const SizedBox(height: 8),
            Card(
              color: theme.colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.feedback_outlined),
                title: const Text('Rejected'),
                subtitle: Text(_sheet.rejectionReason!),
              ),
            ),
          ],
          const SizedBox(height: 16),
          for (var i = 0; i < 7; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    child: Text(
                      '${weekdayLabels[i]} ${_weekStart.add(Duration(days: i)).day}',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  Expanded(
                    child: TextFormField(
                      key: ValueKey('timesheet-day-$i'),
                      controller: _hours[i],
                      enabled: _editable,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Hours ${weekdayLabels[i]}',
                        suffixText: 'h',
                      ),
                      validator: Validators.hours,
                    ),
                  ),
                ],
              ),
            ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Total'),
            trailing: Text('${_total.toStringAsFixed(1)} h',
                key: const ValueKey('timesheet-total'),
                style: theme.textTheme.titleMedium),
          ),
          if (_total > 40)
            Text('${(_total - 40).toStringAsFixed(1)} h will be paid as overtime',
                style: theme.textTheme.bodySmall),
          const SizedBox(height: 24),
          if (_editable) ...[
            FilledButton.icon(
              key: const ValueKey('timesheet-submit'),
              onPressed: _busy ? null : () => _save(submit: true),
              icon: const Icon(Icons.send),
              label: const Text('Submit for approval'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const ValueKey('timesheet-save-draft'),
              onPressed: _busy ? null : () => _save(submit: false),
              child: const Text('Save draft'),
            ),
            if (_sheet.id != null && _sheet.status == TimesheetStatus.draft)
              TextButton(
                key: const ValueKey('timesheet-delete'),
                onPressed: _busy ? null : _delete,
                child: const Text('Delete draft'),
              ),
          ],
          if (_canReview)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('timesheet-reject'),
                    onPressed: _reject,
                    icon: const Icon(Icons.close),
                    label: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('timesheet-approve'),
                    onPressed: _approve,
                    icon: const Icon(Icons.check),
                    label: const Text('Approve'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
