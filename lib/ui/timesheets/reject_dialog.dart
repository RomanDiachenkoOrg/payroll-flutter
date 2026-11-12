import 'package:flutter/material.dart';

/// Asks for a rejection reason. Resolves to `null` when cancelled.
Future<String?> showRejectDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (_) => const _RejectDialog(),
  );
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject timesheet'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const ValueKey('reject-reason'),
          controller: _reason,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason',
            hintText: 'Tell the employee what needs to change',
          ),
          validator: (v) => (v == null || v.trim().length < 5)
              ? 'Please give a reason (at least 5 characters)'
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('reject-confirm'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(_reason.text.trim());
            }
          },
          child: const Text('Reject'),
        ),
      ],
    );
  }
}
