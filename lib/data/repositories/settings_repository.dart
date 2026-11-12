import 'package:sqflite/sqflite.dart';

import '../models/deduction_type.dart';
import '../models/tax_settings.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final Database _db;

  Future<TaxSettings> loadTaxSettings() async {
    final rows = await _db.query('settings');
    return TaxSettings.fromMap({
      for (final r in rows) r['key'] as String: r['value'] as String,
    });
  }

  Future<void> saveTaxSettings(TaxSettings settings) async {
    final batch = _db.batch();
    for (final entry in settings.toMap().entries) {
      batch.insert('settings', {'key': entry.key, 'value': entry.value},
          conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<DeductionType>> deductionTypes() async {
    final rows = await _db.query('deduction_types', orderBy: 'name');
    return rows.map(DeductionType.fromMap).toList();
  }
}
