import 'package:intl/intl.dart';

class TimeFormat {
  const TimeFormat._();

  static final DateFormat _dateTimeFormatter = DateFormat('dd MMM yyyy, HH:mm');
  static final DateFormat _dateFormatter = DateFormat('dd MMM yyyy');

  static DateTime parseApiUtc(String raw) => DateTime.parse(raw).toUtc();

  static String toApiUtc(DateTime dt) => dt.toUtc().toIso8601String();

  static String formatLocalDateTime(DateTime dt) =>
      _dateTimeFormatter.format(dt.toLocal());

  static String formatLocalDate(DateTime dt) =>
      _dateFormatter.format(dt.toLocal());
}
