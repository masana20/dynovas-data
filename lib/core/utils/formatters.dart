import 'package:intl/intl.dart';

class DynovasFormatters {
  DynovasFormatters._();

  static final NumberFormat _ngnFormatter = NumberFormat('#,##0', 'en_NG');
  static final DateFormat _shortDateFormatter = DateFormat('MMM d, h:mm a');
  static final DateFormat _fullDateFormatter = DateFormat(
    'EEE, MMM d yyyy • h:mm a',
  );

  static String ngn(int amount) => '₦${_ngnFormatter.format(amount)}';

  static String shortDate(DateTime dt) => _shortDateFormatter.format(dt);

  static String fullDate(DateTime dt) => _fullDateFormatter.format(dt);

  static String normalizePhone(String raw) =>
      raw.replaceAll(RegExp(r'[^0-9]'), '');

  /// Converts `+234 803 123 4567` or `2348031234567` into local 11-digit `08031234567`.
  static String toLocalNigerianPhone(String raw) {
    final digits = normalizePhone(raw);
    if (digits.length == 13 && digits.startsWith('234')) {
      return '0${digits.substring(3)}';
    }
    if (digits.length == 10 && RegExp(r'^[789]').hasMatch(digits)) {
      return '0$digits';
    }
    return digits;
  }

  /// Formats `08031234567` cleanly as `0803 123 4567` for chips & lists.
  static String formatNigerianPhone(String raw) {
    final local = toLocalNigerianPhone(raw);
    if (local.length == 11) {
      return '${local.substring(0, 4)} ${local.substring(4, 7)} ${local.substring(7)}';
    }
    return local;
  }

  static String? validateNigerianPhone(String? value) {
    final digits = normalizePhone(value ?? '');
    if (digits.isEmpty) {
      return 'Enter a phone number';
    }
    if (digits.length == 11 && digits.startsWith('0')) {
      return null;
    }
    if (digits.length == 13 && digits.startsWith('234')) {
      return null;
    }
    return 'Enter a valid 11-digit Nigerian number (e.g. 08031234567)';
  }
}
