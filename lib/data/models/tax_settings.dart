/// Configurable payroll rates. Percentages are stored as whole numbers
/// (15 means 15%).
class TaxSettings {
  const TaxSettings({
    required this.zeroBandLimit,
    required this.lowerBandLimit,
    required this.lowerBandRate,
    required this.upperBandRate,
    required this.socialRate,
    required this.pensionRate,
    required this.overtimeMultiplier,
    required this.weeklyOvertimeThreshold,
  });

  static const defaults = TaxSettings(
    zeroBandLimit: 1000,
    lowerBandLimit: 4000,
    lowerBandRate: 15,
    upperBandRate: 25,
    socialRate: 5,
    pensionRate: 3,
    overtimeMultiplier: 1.5,
    weeklyOvertimeThreshold: 40,
  );

  /// Monthly gross up to this amount is not taxed.
  final double zeroBandLimit;

  /// Upper limit of the lower band.
  final double lowerBandLimit;
  final double lowerBandRate;
  final double upperBandRate;
  final double socialRate;
  final double pensionRate;
  final double overtimeMultiplier;
  final double weeklyOvertimeThreshold;

  factory TaxSettings.fromMap(Map<String, String> map) {
    const d = TaxSettings.defaults;
    double read(String key, double fallback) =>
        double.tryParse(map[key] ?? '') ?? fallback;
    return TaxSettings(
      zeroBandLimit: read('zero_band_limit', d.zeroBandLimit),
      lowerBandLimit: read('lower_band_limit', d.lowerBandLimit),
      lowerBandRate: read('lower_band_rate', d.lowerBandRate),
      upperBandRate: read('upper_band_rate', d.upperBandRate),
      socialRate: read('social_rate', d.socialRate),
      pensionRate: read('pension_rate', d.pensionRate),
      overtimeMultiplier: read('overtime_multiplier', d.overtimeMultiplier),
      weeklyOvertimeThreshold:
          read('weekly_overtime_threshold', d.weeklyOvertimeThreshold),
    );
  }

  Map<String, String> toMap() => {
        'zero_band_limit': '$zeroBandLimit',
        'lower_band_limit': '$lowerBandLimit',
        'lower_band_rate': '$lowerBandRate',
        'upper_band_rate': '$upperBandRate',
        'social_rate': '$socialRate',
        'pension_rate': '$pensionRate',
        'overtime_multiplier': '$overtimeMultiplier',
        'weekly_overtime_threshold': '$weeklyOvertimeThreshold',
      };

  TaxSettings copyWith({
    double? zeroBandLimit,
    double? lowerBandLimit,
    double? lowerBandRate,
    double? upperBandRate,
    double? socialRate,
    double? pensionRate,
  }) =>
      TaxSettings(
        zeroBandLimit: zeroBandLimit ?? this.zeroBandLimit,
        lowerBandLimit: lowerBandLimit ?? this.lowerBandLimit,
        lowerBandRate: lowerBandRate ?? this.lowerBandRate,
        upperBandRate: upperBandRate ?? this.upperBandRate,
        socialRate: socialRate ?? this.socialRate,
        pensionRate: pensionRate ?? this.pensionRate,
        overtimeMultiplier: overtimeMultiplier,
        weeklyOvertimeThreshold: weeklyOvertimeThreshold,
      );
}
