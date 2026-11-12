import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_flutter/data/models/employee.dart';
import 'package:payroll_flutter/data/models/tax_settings.dart';
import 'package:payroll_flutter/domain/payroll_calculator.dart';

Employee _employee({
  PayType payType = PayType.salaried,
  double annual = 0,
  double rate = 0,
  bool pension = false,
  double other = 0,
}) =>
    Employee(
      id: 1,
      firstName: 'Test',
      lastName: 'Person',
      email: 'test.person@acme.test',
      departmentId: 1,
      jobTitle: 'Tester',
      payType: payType,
      annualSalary: annual,
      hourlyRate: rate,
      hireDate: DateTime(2020, 1, 1),
      pensionOptIn: pension,
      otherDeductions: other,
    );

void main() {
  const calc = PayrollCalculator(TaxSettings.defaults);

  group('income tax', () {
    test('no tax up to 1000', () {
      expect(calc.incomeTax(0), 0);
      expect(calc.incomeTax(1000), 0);
    });

    test('15% between 1000 and 4000', () {
      expect(calc.incomeTax(2000), 150);
      expect(calc.incomeTax(4000), 450);
    });

    test('25% above 4000', () {
      expect(calc.incomeTax(5000), 700);
      expect(calc.incomeTax(10000), 1950);
    });
  });

  group('overtime split', () {
    test('a 40 hour week has no overtime', () {
      final split = calc.splitWeek(40);
      expect(split.regular, 40);
      expect(split.overtime, 0);
    });

    test('hours above 40 are overtime', () {
      final split = calc.splitWeek(46.5);
      expect(split.regular, 40);
      expect(split.overtime, 6.5);
    });

    test('overtime is computed per week, not per month', () {
      final split = calc.splitWeeks([44, 36, 40, 42]);
      expect(split.regular, 156);
      expect(split.overtime, 6);
    });
  });

  group('calculate', () {
    test('salaried employee with pension and other deductions', () {
      final r = calc.calculate(
          _employee(annual: 60000, pension: true, other: 120));
      expect(r.gross, 5000);
      expect(r.incomeTax, 700);
      expect(r.socialContribution, 250);
      expect(r.pension, 150);
      expect(r.otherDeductions, 120);
      expect(r.net, 3780);
    });

    test('hourly employee with overtime', () {
      final r = calc.calculate(
        _employee(payType: PayType.hourly, rate: 20),
        weeklyHours: [45, 40, 40, 40],
      );
      // 160 regular * 20 + 5 overtime * 30
      expect(r.regularHours, 160);
      expect(r.overtimeHours, 5);
      expect(r.gross, 3350);
      expect(r.incomeTax, 352.5);
      expect(r.socialContribution, 167.5);
      expect(r.pension, 0);
      expect(r.net, 2830);
    });

    test('hourly employee without approved hours earns nothing', () {
      final r = calc.calculate(_employee(payType: PayType.hourly, rate: 25));
      expect(r.gross, 0);
      expect(r.net, 0);
    });

    test('results are rounded to cents', () {
      final r = calc.calculate(_employee(annual: 50000));
      expect(r.gross, 4166.67);
      expect(r.incomeTax, 491.67);
      expect(r.socialContribution, 208.33);
      expect(r.net, 3466.67);
    });
  });
}
