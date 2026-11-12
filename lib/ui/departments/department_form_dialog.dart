import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/validators.dart';
import '../../data/models/department.dart';
import '../../data/repositories/department_repository.dart';
import '../../state/repository_providers.dart';

Future<Department?> showDepartmentFormDialog(BuildContext context, WidgetRef ref,
    {Department? initial}) {
  return showDialog<Department>(
    context: context,
    builder: (_) => _DepartmentFormDialog(
      initial: initial,
      repository: ref.read(departmentRepositoryProvider),
    ),
  );
}

class _DepartmentFormDialog extends StatefulWidget {
  const _DepartmentFormDialog({this.initial, required this.repository});

  final Department? initial;
  final DepartmentRepository repository;

  @override
  State<_DepartmentFormDialog> createState() => _DepartmentFormDialogState();
}

class _DepartmentFormDialogState extends State<_DepartmentFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _code = TextEditingController(text: widget.initial?.code);
  late final _costCenter = TextEditingController(text: widget.initial?.costCenter);
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _costCenter.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    _nameError = null;
    if (!_formKey.currentState!.validate()) return;
    final exists = await widget.repository
        .nameExists(_name.text, excludeId: widget.initial?.id);
    if (!mounted) return;
    if (exists) {
      setState(() => _nameError = 'A department with this name already exists');
      _formKey.currentState!.validate();
      return;
    }
    final base = widget.initial;
    final result = Department(
      id: base?.id,
      name: _name.text.trim(),
      code: _code.text.trim().toUpperCase(),
      costCenter: _costCenter.text.trim(),
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'New department' : 'Edit department'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const ValueKey('department-name'),
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name *'),
              validator: (v) =>
                  Validators.required(v, field: 'Name') ?? _nameError,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('department-code'),
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Code *'),
              validator: (v) {
                final missing = Validators.required(v, field: 'Code');
                if (missing != null) return missing;
                if (v!.trim().length > 6) return 'Use at most 6 characters';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('department-cost-center'),
              controller: _costCenter,
              decoration: const InputDecoration(labelText: 'Cost center'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('department-save'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
