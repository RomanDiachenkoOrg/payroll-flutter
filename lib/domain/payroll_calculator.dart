import 'dart:math' as math;

import '../core/money.dart';
import '../data/models/employee.dart';
import '../data/models/tax_settings.dart';

class HoursSplit {
  const HoursSplit(this.regular, this.overtime);

  final double regular;
  final double overtime;

  HoursSplit operator +(HoursSplit other) =>
      HoursSplit(regular + other.regular, overtime + other.overtime);
}

class PayrollResult {
  const PayrollResult({
    required this.gross,
    required this.regularHours,
    required this.overtimeHours,
    required this.incomeTax,
    required this.socialContribution,
    required this.pension,
    required this.otherDeductions,
    required this.net,
  });

  final double gross;
  final double regularHours;
  final double overtimeHours;
  final double incomeTax;
  final double socialContribution;
  final double pension;
  final double otherDeductions;
  final double net;

  double get totalDeductions =>
      incomeTax + socialContribution + pension + otherDeductions;
}

/// Monthly payroll calculation.
///
/// * Salaried: gross = annual salary / 12.
/// * Hourly: gross = rate * regular + rate * multiplier * overtime, where
///   overtime is anything above the weekly threshold (40h by default).
/// * Income tax is progressive on the monthly gross.
/// * Social contribution and optional pension are flat percentages of gross.
class PayrollCalculator {
  const PayrollCalculator(this.settings);

  final TaxSettings settings;

  /// Splits the hours worked in one week into regular and overtime hours.
  HoursSplit splitWeek(double hours) {
    final threshold = settings.weeklyOvertimeThreshold;
    final regular = math.min(hours, threshold);
    final overtime = math.max(0.0, hours - threshold);
    return HoursSplit(regular, overtime);
  }

  HoursSplit splitWeeks(Iterable<double> weeklyTotals) => weeklyTotals
      .map(splitWeek)
      .fold(const HoursSplit(0, 0), (sum, week) => sum + week);

  double grossFor(Employee employee, HoursSplit hours) {
    switch (employee.payType) {
      case PayType.salaried:
        return roundMoney(employee.annualSalary / 12);
      case PayType.hourly:
        final rate = employee.hourlyRate;
        return roundMoney(rate * hours.regular +
            rate * settings.overtimeMultiplier * hours.overtime);
    }
  }

  double incomeTax(double gross) {
    final zero = settings.zeroBandLimit;
    final lower = settings.lowerBandLimit;
    final lowerTaxable = (math.min(gross, lower) - zero).clamp(0.0, lower - zero);
    final upperTaxable = math.max(0.0, gross - lower);
    final tax = lowerTaxable * settings.lowerBandRate / 100 +
        upperTaxable * settings.upperBandRate / 100;
    return roundMoney(tax);
  }

  PayrollResult calculate(
    Employee employee, {
    Iterable<double> weeklyHours = const [],
  }) {
    final hours = employee.payType == PayType.hourly
        ? splitWeeks(weeklyHours)
        : const HoursSplit(0, 0);
    final gross = grossFor(employee, hours);
    final tax = incomeTax(gross);
    final social = roundMoney(gross * settings.socialRate / 100);
    final pension = employee.pensionOptIn
        ? roundMoney(gross * settings.pensionRate / 100)
        : 0.0;
    final other = roundMoney(employee.otherDeductions);
    final net = roundMoney(gross - tax - social - pension - other);
    return PayrollResult(
      gross: gross,
      regularHours: hours.regular,
      overtimeHours: hours.overtime,
      incomeTax: tax,
      socialContribution: social,
      pension: pension,
      otherDeductions: other,
      net: net,
    );
  }
}
