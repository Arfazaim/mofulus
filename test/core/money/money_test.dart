import 'package:decimal/decimal.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mofulus/core/money/idr_input_formatter.dart';
import 'package:mofulus/core/money/money.dart';

void main() {
  group('Money', () {
    test('formats whole IDR without ,00 and preserves non-zero cents', () {
      expect(Money.formatIdr(Money.parse('150000.00')), 'Rp 150.000');
      expect(Money.formatIdr(Money.parse('150000.50')), 'Rp 150.000,50');
      expect(Money.formatIdr(Money.parse('-45000.00')), '-Rp 45.000');
      expect(
        Money.formatIdr(Money.parse('0'), withSymbol: false),
        '0',
      );
    });

    test('preserves 16-digit precision without IEEE-754 double rounding', () {
      final large = Money.parse('9999999999999999.99');
      expect(Money.toApiString(large), '9999999999999999.99');
      expect(
        Money.formatIdr(large),
        'Rp 9.999.999.999.999.999,99',
      );

      final sum = Money.parse('0.10') + Money.parse('0.20');
      expect(sum, Decimal.parse('0.30'));
      expect(Money.toApiString(sum), '0.30');
    });

    test('parses formatted IDR user input', () {
      expect(Money.tryParseIdrInput('150.000'), Decimal.parse('150000'));
      expect(Money.tryParseIdrInput('150.000,25'), Decimal.parse('150000.25'));
      expect(Money.tryParseIdrInput(''), isNull);
    });
  });

  group('IdrInputFormatter', () {
    test('formats thousand separators and strips non-digits', () {
      const formatter = IdrInputFormatter();
      const oldVal = TextEditingValue.empty;
      final res = formatter.formatEditUpdate(
        oldVal,
        const TextEditingValue(
          text: '1500000',
          selection: TextSelection.collapsed(offset: 7),
        ),
      );
      expect(res.text, '1.500.000');
      expect(res.selection.baseOffset, 9);
    });

    test('supports optional 2-digit decimals', () {
      const formatter = IdrInputFormatter(allowDecimals: true);
      final res = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '45000,759',
          selection: TextSelection.collapsed(offset: 9),
        ),
      );
      expect(res.text, '45.000,75');
    });
  });
}
