/// Form field validators shared across screens. Each returns `null` when the
/// value is valid, or a user facing error message.
class Validators {
  Validators._();

  static final _emailPattern =
      RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$');

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field is required';
    }
    return null;
  }

  static String? email(String? value) {
    final missing = required(value, field: 'Email');
    if (missing != null) return missing;
    if (!_emailPattern.hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    return null;
  }

  static String? positiveAmount(String? value, {String field = 'Amount'}) {
    final missing = required(value, field: field);
    if (missing != null) return missing;
    final parsed = double.tryParse(value!.trim().replaceAll(',', ''));
    if (parsed == null) return '$field must be a number';
    if (parsed <= 0) return '$field must be greater than 0';
    return null;
  }

  static String? percent(String? value, {String field = 'Rate'}) {
    final missing = required(value, field: field);
    if (missing != null) return missing;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null) return '$field must be a number';
    if (parsed < 0 || parsed > 100) return '$field must be between 0 and 100';
    return null;
  }

  static String? hours(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = double.tryParse(value.trim());
    if (parsed == null) return 'Number';
    if (parsed < 0 || parsed > 24) return '0-24';
    return null;
  }

  static String? hireDate(DateTime? value, {DateTime? now}) {
    if (value == null) return 'Hire date is required';
    final today = now ?? DateTime.now();
    if (value.year > today.year) {
      return 'Hire date cannot be in the future';
    }
    return null;
  }
}
