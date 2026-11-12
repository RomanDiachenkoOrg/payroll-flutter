import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/validators.dart';
import '../../data/models/tax_settings.dart';
import '../../state/admin_providers.dart';
import '../../state/audit_logger.dart';
import '../../state/payroll_providers.dart';
import '../../state/repository_providers.dart';
import '../common/async_value_view.dart';
import '../common/confirm_dialog.dart';

class TaxSettingsScreen extends ConsumerWidget {
  const TaxSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(taxSettingsProvider);
    final deductions = ref.watch(deductionTypesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Tax & rates')),
      body: AsyncValueView<TaxSettings>(
        value: settings,
        data: (s) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _TaxForm(initial: s),
            const SizedBox(height: 24),
            Text('Deduction types', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            AsyncValueView(
              value: deductions,
              data: (items) => Card(
                child: Column(
                  children: [
                    for (final d in items)
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.remove_circle_outline),
                        title: Text(d.name),
                        trailing: Text('${formatUsd(d.defaultAmount)} / month'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaxForm extends ConsumerStatefulWidget {
  const _TaxForm({required this.initial});

  final TaxSettings initial;

  @override
  ConsumerState<_TaxForm> createState() => _TaxFormState();
}

class _TaxFormState extends ConsumerState<_TaxForm> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c;

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  @override
  void initState() {
    super.initState();
    final s = widget.initial;
    _c = {
      'zero': TextEditingController(text: _fmt(s.zeroBandLimit)),
      'lower': TextEditingController(text: _fmt(s.lowerBandLimit)),
      'lowerRate': TextEditingController(text: _fmt(s.lowerBandRate)),
      'upperRate': TextEditingController(text: _fmt(s.upperBandRate)),
      'social': TextEditingController(text: _fmt(s.socialRate)),
      'pension': TextEditingController(text: _fmt(s.pensionRate)),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(String key) => double.parse(_c[key]!.text.trim());

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_v('lower') <= _v('zero')) {
      showMessage(context, 'The 15% band limit must be above the tax-free limit.',
          error: true);
      return;
    }
    final updated = widget.initial.copyWith(
      zeroBandLimit: _v('zero'),
      lowerBandLimit: _v('lower'),
      lowerBandRate: _v('lowerRate'),
      upperBandRate: _v('upperRate'),
      socialRate: _v('social'),
      pensionRate: _v('pension'),
    );
    await ref.read(settingsRepositoryProvider).saveTaxSettings(updated);
    await ref
        .read(auditLoggerProvider)
        .record('UPDATE', 'Settings', details: 'Tax brackets and rates updated');
    ref.invalidate(taxSettingsProvider);
    if (mounted) showMessage(context, 'Settings saved');
  }

  Widget _field(String key, String label, {bool percent = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: ValueKey('tax-$key'),
        controller: _c[key],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          suffixText: percent ? '%' : null,
          prefixText: percent ? null : r'$ ',
        ),
        validator: percent
            ? (v) => Validators.percent(v, field: label)
            : (v) => Validators.positiveAmount(v, field: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Income tax brackets (monthly gross)',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _field('zero', 'Tax-free up to'),
          _field('lower', 'Lower band up to'),
          _field('lowerRate', 'Lower band rate', percent: true),
          _field('upperRate', 'Upper band rate', percent: true),
          const SizedBox(height: 8),
          Text('Contributions', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _field('social', 'Social contribution', percent: true),
          _field('pension', 'Pension (opt-in)', percent: true),
          FilledButton(
            key: const ValueKey('tax-save'),
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
