import 'package:intl/intl.dart';

final _usd = NumberFormat.currency(locale: 'en_US', symbol: r'$');
final _plain = NumberFormat('0.00', 'en_US');

/// Rounds [value] to 2 decimals using half-up rounding.
///
/// Works on the decimal string representation to avoid binary floating
/// point artefacts such as `1.005 * 100 == 100.49999999999999`.
double roundMoney(double value) {
  final negative = value < 0;
  final abs = value.abs();
  final text = abs.toStringAsFixed(6);
  final dot = text.indexOf('.');
  final whole = int.parse(text.substring(0, dot));
  final fraction = text.substring(dot + 1);
  var cents = int.parse(fraction.substring(0, 2));
  final third = int.parse(fraction.substring(2, 3));
  var total = whole * 100 + cents;
  if (third >= 5) {
    total += 1;
  }
  final result = total / 100;
  return negative ? -result : result;
}

String formatUsd(double value) => _usd.format(value);

/// Formats an amount without currency symbol, e.g. for CSV export.
String formatAmount(double value) => _plain.format(value);
