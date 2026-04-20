import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final NumberFormat _formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static String format(double amount) => _formatter.format(amount);
  static String formatInt(int amount) => _formatter.format(amount);
}

class DateFormatter {
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy', 'id_ID');
  static final DateFormat _dateTimeFormat =
      DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
  static final DateFormat _timeFormat = DateFormat('HH:mm');
  static final DateFormat _dayFormat = DateFormat('EEEE, dd MMMM yyyy', 'id_ID');

  static String formatDate(DateTime dt) => _dateFormat.format(dt);
  static String formatDateTime(DateTime dt) => _dateTimeFormat.format(dt);
  static String formatTime(DateTime dt) => _timeFormat.format(dt);
  static String formatDay(DateTime dt) => _dayFormat.format(dt);

  static String dbFormat(DateTime dt) =>
      DateFormat('yyyy-MM-dd HH:mm:ss').format(dt);

  static DateTime? parseDb(String? s) {
    if (s == null) return null;
    try {
      return DateFormat('yyyy-MM-dd HH:mm:ss').parse(s);
    } catch (_) {
      return null;
    }
  }
}
