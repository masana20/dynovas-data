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
