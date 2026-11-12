import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/validators.dart';
import '../../data/models/department.dart';
import '../../data/models/employee.dart';
import '../../state/repository_providers.dart';

/// Employee create / edit form with client side validation and a unique
/// email check against the database on submit.
class EmployeeForm extends ConsumerStatefulWidget {
  const EmployeeForm({
    super.key,
    this.initial,
    required this.departments,
    required this.onSubmit,
  });

  final Employee? initial;
  final List<Department> departments;
  final Future<void> Function(Employee employee) onSubmit;

  @override
  ConsumerState<EmployeeForm> createState() => _EmployeeFormState();
}

class _EmployeeFormState extends ConsumerState<EmployeeForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _email;
  late final TextEditingController _title;
  late final TextEditingController _pay;
  late final TextEditingController _other;
  late final TextEditingController _hireDateText;
  int? _departmentId;
  PayType _payType = PayType.salaried;
  DateTime? _hireDate;
  bool _pension = false;
  bool _saving = false;
  String? _emailError;

  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    _first = TextEditingController(text: e?.firstName);
    _last = TextEditingController(text: e?.lastName);
    _email = TextEditingController(text: e?.email);
    _title = TextEditingController(text: e?.jobTitle);
    _payType = e?.payType ?? PayType.salaried;
    _pay = TextEditingController(
      text: e == null
          ? ''
          : (_payType == PayType.salaried ? e.annualSalary : e.hourlyRate)
              .toStringAsFixed(2),
    );
    _other = TextEditingController(
        text: e == null ? '0' : e.otherDeductions.toStringAsFixed(2));
    _departmentId = e?.departmentId;
    _hireDate = e?.hireDate;
    _hireDateText = TextEditingController(
        text: _hireDate == null ? '' : formatDate(_hireDate!));
    _pension = e?.pensionOptIn ?? false;
  }

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _title, _pay, _other, _hireDateText]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickHireDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _hireDate ?? now,
      firstDate: DateTime(1990),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Hire date',
    );
    if (picked != null) {
      setState(() {
        _hireDate = picked;
        _hireDateText.text = formatDate(picked);
      });
    }
  }

  Future<void> _submit() async {
    setState(() => _emailError = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final exists = await ref
          .read(employeeRepositoryProvider)
          .emailExists(_email.text, excludeId: widget.initial?.id);
      if (exists) {
        setState(() => _emailError = 'An employee with this email already exists');
        _formKey.currentState!.validate();
        return;
      }
      final pay = double.parse(_pay.text.trim().replaceAll(',', ''));
      final base = widget.initial;
      final employee = Employee(
        id: base?.id,
        firstName: _first.text.trim(),
        lastName: _last.text.trim(),
        email: _email.text.trim(),
        departmentId: _departmentId!,
        jobTitle: _title.text.trim(),
        payType: _payType,
        annualSalary: _payType == PayType.salaried ? pay : 0,
        hourlyRate: _payType == PayType.hourly ? pay : 0,
        hireDate: _hireDate!,
        active: base?.active ?? true,
        pensionOptIn: _pension,
        otherDeductions: double.tryParse(_other.text.trim()) ?? 0,
      );
      await widget.onSubmit(employee);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 16);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  key: const ValueKey('employee-first-name'),
                  controller: _first,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'First name *'),
                  validator: (v) => Validators.required(v, field: 'First name'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  key: const ValueKey('employee-last-name'),
                  controller: _last,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Last name *'),
                  validator: (v) => Validators.required(v, field: 'Last name'),
                ),
              ),
            ],
          ),
          gap,
          TextFormField(
            key: const ValueKey('employee-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Work email *'),
            validator: (v) => Validators.email(v) ?? _emailError,
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
          ),
          gap,
          DropdownButtonFormField<int>(
            key: const ValueKey('employee-department'),
            value: _departmentId,
            decoration: const InputDecoration(labelText: 'Department *'),
            items: [
              for (final d in widget.departments)
                DropdownMenuItem(value: d.id, child: Text(d.name)),
            ],
            onChanged: (v) => setState(() => _departmentId = v),
            validator: (v) => v == null ? 'Department is required' : null,
          ),
          gap,
          TextFormField(
            key: const ValueKey('employee-job-title'),
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Job title *'),
            validator: (v) => Validators.required(v, field: 'Job title'),
          ),
          gap,
          Text('Pay type', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<PayType>(
            key: const ValueKey('employee-pay-type'),
            segments: const [
              ButtonSegment(
                  value: PayType.salaried,
                  label: Text('Salaried'),
                  icon: Icon(Icons.work_outline)),
              ButtonSegment(
                  value: PayType.hourly,
                  label: Text('Hourly'),
                  icon: Icon(Icons.schedule)),
            ],
            selected: {_payType},
            onSelectionChanged: (s) => setState(() => _payType = s.first),
          ),
          gap,
          TextFormField(
            key: const ValueKey('employee-pay'),
            controller: _pay,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: _payType == PayType.salaried
                  ? 'Annual salary (USD) *'
                  : 'Hourly rate (USD) *',
              prefixText: r'$ ',
            ),
            validator: (v) => Validators.positiveAmount(v,
                field: _payType == PayType.salaried ? 'Salary' : 'Hourly rate'),
          ),
          gap,
          TextFormField(
            key: const ValueKey('employee-hire-date'),
            controller: _hireDateText,
            readOnly: true,
            onTap: _pickHireDate,
            decoration: const InputDecoration(
              labelText: 'Hire date *',
              suffixIcon: Icon(Icons.calendar_today_outlined),
            ),
            validator: (_) => Validators.hireDate(_hireDate),
          ),
          gap,
          TextFormField(
            key: const ValueKey('employee-other-deductions'),
            controller: _other,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Other monthly deductions',
              helperText: 'Health insurance, union dues, etc.',
              prefixText: r'$ ',
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return null;
              final parsed = double.tryParse(v.trim());
              if (parsed == null || parsed < 0) return 'Enter 0 or a positive amount';
              return null;
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            key: const ValueKey('employee-pension'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Pension scheme'),
            subtitle: const Text('Employee contributes 3% of gross pay'),
            value: _pension,
            onChanged: (v) => setState(() => _pension = v),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const ValueKey('employee-save'),
            onPressed: _saving ? null : _submit,
            icon: const Icon(Icons.save_outlined),
            label: Text(widget.initial == null ? 'Create employee' : 'Save changes'),
          ),
        ],
      ),
    );
  }
}
