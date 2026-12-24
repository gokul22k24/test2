import 'package:intl/intl.dart';

/// Formats automotive telemetry units based on user preferences (PSI/bar, km/mi).
abstract final class UnitFormatter {
  static const double _psiToBar = 0.0689476;
  static const double _psiToKpa = 6.894757;
  static const double _kmToMi = 0.621371;

  static double toPsi(double value, {String unit = 'PSI'}) {
    final lower = unit.toLowerCase();
    if (lower == 'bar') return value / _psiToBar;
    if (lower == 'kpa') return value / _psiToKpa;
    return value;
  }

  static double fromPsi(double psi, {String unit = 'PSI'}) {
    final lower = unit.toLowerCase();
    if (lower == 'bar') return psi * _psiToBar;
    if (lower == 'kpa') return psi * _psiToKpa;
    return psi;
  }

  static String pressure(double psi, {String unit = 'PSI', int decimals = 1}) {
    final lower = unit.toLowerCase();
    if (lower == 'bar') {
      return '${(psi * _psiToBar).toStringAsFixed(2)} bar';
    }
    if (lower == 'kpa') {
      return '${(psi * _psiToKpa).round()} kPa';
    }
    final formatted =
        decimals == 0 ? psi.toStringAsFixed(0) : psi.toStringAsFixed(decimals);
    return '$formatted PSI';
  }

  static String pressureValueOnly(double psi, {String unit = 'PSI'}) {
    final lower = unit.toLowerCase();
    if (lower == 'bar') {
      return (psi * _psiToBar).toStringAsFixed(2);
    }
    if (lower == 'kpa') {
      return (psi * _psiToKpa).round().toString();
    }
    return psi.toStringAsFixed(1);
  }

  static String distance(num km, {String unit = 'km'}) {
    final formatter = NumberFormat.decimalPattern();
    if (unit.toLowerCase() == 'mi') {
      return '${formatter.format((km * _kmToMi).round())} mi';
    }
    return '${formatter.format(km.round())} km';
  }

  static String treadMm(double mm) => '${mm.toStringAsFixed(1)} mm';

  static String treadConditionLabel(double mm) {
    if (mm <= 1.6) return 'Critical';
    if (mm <= 3.0) return 'Worn';
    if (mm <= 4.5) return 'Fair';
    return 'Healthy';
  }

  static String shortDate(DateTime date) => DateFormat('d MMM').format(date);

  static String relativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('d MMM y').format(date);
  }

  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
