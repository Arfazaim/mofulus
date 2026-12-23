import 'package:flutter/services.dart';

/// Formats numeric IDR input with thousand-dot separators without using `double`.
/// Example: `150000` -> `150.000`, or `150000,5` -> `150.000,5` when [allowDecimals] is true.
class IdrInputFormatter extends TextInputFormatter {
  const IdrInputFormatter({this.allowDecimals = false, this.maxIntDigits = 16});

  final bool allowDecimals;
  final int maxIntDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) {
      return const TextEditingValue();
    }

    final digitsRightOfCursor = _countSignificantChars(
      raw.substring(newValue.selection.end.clamp(0, raw.length)),
    );

    final normalized = _normalize(raw);
    if (normalized.isEmpty) {
      return const TextEditingValue();
    }

    final formatted = _formatNormalized(normalized);
    final cursorOffset = _offsetFromRight(formatted, digitsRightOfCursor);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }

  String _normalize(String input) {
    final buf = StringBuffer();
    var hasComma = false;
    var intCount = 0;
    var fracCount = 0;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final isDigit = ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
      if (isDigit) {
        if (!hasComma) {
          if (intCount >= maxIntDigits) continue;
          intCount++;
          buf.write(ch);
        } else if (fracCount < 2) {
          fracCount++;
          buf.write(ch);
        }
      } else if (allowDecimals && ch == ',' && !hasComma) {
        hasComma = true;
        if (buf.isEmpty) {
          buf.write('0');
          intCount = 1;
        }
        buf.write(',');
      }
    }

    final result = buf.toString();
    final commaIdx = result.indexOf(',');
    final intPart = commaIdx == -1 ? result : result.substring(0, commaIdx);
    final fracPart = commaIdx == -1 ? '' : result.substring(commaIdx);

    final trimmedInt = intPart.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    return '$trimmedInt$fracPart';
  }

  String _formatNormalized(String normalized) {
    final commaIdx = normalized.indexOf(',');
    final intPart =
        commaIdx == -1 ? normalized : normalized.substring(0, commaIdx);
    final fracPart = commaIdx == -1 ? '' : normalized.substring(commaIdx);

    if (intPart.length <= 3) return '$intPart$fracPart';

    final buf = StringBuffer();
    final firstGroup = intPart.length % 3;
    var idx = 0;
    if (firstGroup > 0) {
      buf.write(intPart.substring(0, firstGroup));
      idx = firstGroup;
    }
    while (idx < intPart.length) {
      if (buf.isNotEmpty) buf.write('.');
      buf.write(intPart.substring(idx, idx + 3));
      idx += 3;
    }
    return '$buf$fracPart';
  }

  int _countSignificantChars(String suffix) {
    var count = 0;
    for (var i = 0; i < suffix.length; i++) {
      final ch = suffix[i];
      final isDigit = ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
      if (isDigit || (allowDecimals && ch == ',')) {
        count++;
      }
    }
    return count;
  }

  int _offsetFromRight(String formatted, int significantRightCount) {
    if (significantRightCount <= 0) return formatted.length;
    var seen = 0;
    for (var i = formatted.length - 1; i >= 0; i--) {
      final ch = formatted[i];
      final isDigit = ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57;
      if (isDigit || (allowDecimals && ch == ',')) {
        seen++;
        if (seen == significantRightCount) {
          return i;
        }
      }
    }
    return 0;
  }
}
