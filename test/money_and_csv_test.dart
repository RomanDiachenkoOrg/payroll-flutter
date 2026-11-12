import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_flutter/core/csv.dart';
import 'package:payroll_flutter/core/money.dart';

void main() {
  group('roundMoney', () {
    test('rounds half up', () {
      expect(roundMoney(1.005), 1.01);
      expect(roundMoney(2.675), 2.68);
      expect(roundMoney(10.004), 10.0);
    });

    test('handles negative values symmetrically', () {
      expect(roundMoney(-1.005), -1.01);
    });
  });

  test('formatUsd', () {
    expect(formatUsd(1234.5), r'$1,234.50');
  });

  group('CsvWriter', () {
    test('quotes cells containing separators and quotes', () {
      final csv = toCsv(['a', 'b'], [
        ['plain', 'with, comma'],
        ['say "hi"', null],
      ]);
      expect(csv.trim().split('\n'), [
        'a,b',
        'plain,"with, comma"',
        '"say ""hi""",',
      ]);
    });
  });
}
