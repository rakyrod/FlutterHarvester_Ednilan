import 'package:intl/intl.dart';

final _wholeNumber = NumberFormat('#,##0', 'en_US');
final _twoDecimals = NumberFormat('#,##0.00', 'en_US');

/// ₱8,750 or ₱8,750.50
String peso(num value) {
  final isWhole = value == value.roundToDouble();
  return '₱${isWhole ? _wholeNumber.format(value) : _twoDecimals.format(value)}';
}

/// 2.5 ha, 1 ha
String hectares(double h) {
  final text = h == h.roundToDouble() ? h.toInt().toString() : h.toString();
  return '$text ha';
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Key used to store a date in Firestore, e.g. "2026-12-03".
String dateKey(DateTime d) => DateFormat('yyyy-MM-dd', 'en_US').format(d);

DateTime? parseDateKey(String key) => DateTime.tryParse(key);

/// Dec 3
String shortDate(DateTime d) => DateFormat('MMM d', 'en_US').format(d);

/// Dec 3, 2026
String longDate(DateTime d) => DateFormat('MMM d, yyyy', 'en_US').format(d);

/// Dec 3 (Thu)
String dayLabel(DateTime d) => DateFormat('MMM d (EEE)', 'en_US').format(d);

/// Asks Cloudinary for a smaller, compressed copy of a photo so lists load
/// faster on weak provincial signal.
String cloudinaryThumb(String url, {int width = 800}) {
  const marker = '/image/upload/';
  if (!url.contains('res.cloudinary.com') || !url.contains(marker)) return url;
  return url.replaceFirst(marker, '${marker}w_$width,q_auto,f_auto/');
}
