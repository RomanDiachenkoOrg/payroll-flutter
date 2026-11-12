import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_flutter/core/validators.dart';

void main() {
  test('required', () {
    expect(Validators.required(''), isNotNull);
    expect(Validators.required('  '), isNotNull);
    expect(Validators.required('x'), isNull);
  });

  test('email', () {
    expect(Validators.email('admin@acme.test'), isNull);
    expect(Validators.email('admin@acme'), 'Enter a valid email address');
    expect(Validators.email(''), 'Email is required');
  });

  test('positive amount', () {
    expect(Validators.positiveAmount('1200'), isNull);
    expect(Validators.positiveAmount('0'), contains('greater than 0'));
    expect(Validators.positiveAmount('-5'), contains('greater than 0'));
    expect(Validators.positiveAmount('abc'), contains('number'));
  });

  test('hours per day are between 0 and 24', () {
    expect(Validators.hours('8'), isNull);
    expect(Validators.hours(''), isNull);
    expect(Validators.hours('24.5'), isNotNull);
    expect(Validators.hours('-1'), isNotNull);
  });

  test('hire date', () {
    final now = DateTime(2026, 6, 15);
    expect(Validators.hireDate(null, now: now), isNotNull);
    expect(Validators.hireDate(DateTime(2024, 3, 1), now: now), isNull);
    expect(Validators.hireDate(DateTime(2027, 1, 10), now: now), isNotNull);
  });
}
