import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

/// Fixed-point money helpers backed strictly by [Decimal] (never `double`).
class Money {
  const Money._();

  static final _idSymbols = NumberFormat.decimalPattern('id_ID').symbols;

  static Decimal parse(String raw) => Decimal.parse(raw.trim());

  static Decimal? tryParse(String raw) => Decimal.tryParse(raw.trim());

  /// Formats [value] for the API (`^-?[0-9]{1,16}(\.[0-9]{1,2})?$`).
  static String toApiString(Decimal value) => value.toStringAsFixed(2);

  /// Formats [value] as Indonesian Rupiah without converting to `double`.
  /// Whole numbers omit `,00` (e.g. `Rp 150.000`).
  static String formatIdr(Decimal value, {bool withSymbol = true}) {
    final fixed = value.toStringAsFixed(2);
    final isNegative = fixed.startsWith('-');
    final unsigned = isNegative ? fixed.substring(1) : fixed;
    final parts = unsigned.split('.');
    final intDigits = parts[0];
    final fracDigits = parts.length > 1 ? parts[1] : '00';

    final groupedInt = _groupThousands(intDigits, _idSymbols.GROUP_SEP);
    final fracPart =
        fracDigits == '00' ? '' : '${_idSymbols.DECIMAL_SEP}$fracDigits';
    final prefix = withSymbol ? 'Rp ' : '';
    final sign = isNegative ? '-' : '';
    return '$sign$prefix$groupedInt$fracPart';
  }

  /// Parses user-entered IDR text like `150.000` or `150.000,50` into [Decimal].
  static Decimal? tryParseIdrInput(String input) {
    final cleaned = input.trim().replaceAll('Rp', '').replaceAll(' ', '');
    if (cleaned.isEmpty) return null;

    final withoutDots = cleaned.replaceAll('.', '');
    final normalized = withoutDots.replaceAll(',', '.');
    return Decimal.tryParse(normalized);
  }

  static String _groupThousands(String digits, String sep) {
    if (digits.length <= 3) return digits;
    final buf = StringBuffer();
    final firstGroupLen = digits.length % 3;
    var index = 0;
    if (firstGroupLen > 0) {
      buf.write(digits.substring(0, firstGroupLen));
      index = firstGroupLen;
    }
    while (index < digits.length) {
      if (buf.isNotEmpty) buf.write(sep);
      buf.write(digits.substring(index, index + 3));
      index += 3;
    }
    return buf.toString();
  }
}
