import 'package:intl/intl.dart';

final _iso = DateFormat('yyyy-MM-dd');
final _display = DateFormat('MMM d, yyyy');
final _month = DateFormat('MMMM yyyy');
final _dateTime = DateFormat('MMM d, yyyy HH:mm');

String toIsoDate(DateTime d) => _iso.format(d);

DateTime parseIsoDate(String s) => DateTime.parse(s);

String formatDate(DateTime d) => _display.format(d);

String formatMonth(DateTime d) => _month.format(d);

String formatDateTime(DateTime d) => _dateTime.format(d);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Monday of the week containing [d].
DateTime startOfWeek(DateTime d) {
  return DateTime(d.year, d.month, d.day - (d.weekday - DateTime.monday));
}

DateTime firstDayOfMonth(DateTime d) => DateTime(d.year, d.month, 1);

DateTime lastDayOfMonth(DateTime d) => DateTime(d.year, d.month + 1, 0);

const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
