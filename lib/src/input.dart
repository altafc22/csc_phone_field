import 'package:flutter/services.dart';

import 'country.dart';
import 'engine.dart';

/// Groups the digits of a number while it is typed, pasted or filled in.
class PhoneInputFormatter extends TextInputFormatter {
  /// Creates the formatter.
  PhoneInputFormatter({
    required this.country,
    required this.onCountry,
    required this.format,
    required this.limitLength,
  });

  /// The selected country.
  final CscPhoneCountry Function() country;

  /// Selects the country of a number that came with its calling code. Returns
  /// whether that is allowed.
  final bool Function(CscPhoneCountry country) onCountry;

  /// Whether to put spaces between the groups.
  final bool format;

  /// Whether to stop at the longest number of the country.
  final bool limitLength;

  /// The text for [digits] in [country].
  static String textFor(
    CscPhoneCountry country,
    String digits, {
    required bool format,
  }) => format ? formatTyped(country.rules, digits) : digits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final typed = TypedDigits.read(newValue.text);
    var digits = typed.digits;
    final end = newValue.selection.isValid
        ? newValue.selection.end
        : newValue.text.length;
    var before = _digitsIn(newValue.text.substring(0, end));
    final oldDigits = TypedDigits.read(oldValue.text).digits;

    if (typed.isInternational) {
      final parsed = parseInternational(digits, near: country().rules);
      // Until the calling code is there, leave what is typed.
      if (parsed == null) return _plain('+$digits', before + 1);
      final target = CscPhoneCountry.fromRules(parsed.rules);
      final isSame = target.rules.dialCode == country().rules.dialCode;
      if ((isSame && target == country()) || onCountry(target) || isSame) {
        before -= digits.length - parsed.national.length;
        digits = parsed.national;
      } else {
        return _plain('+$digits', before + 1);
      }
    } else if ((digits.length - oldDigits.length).abs() > 3) {
      // Pasted or filled in, perhaps with a calling code but no plus sign.
      final parsed = parseLocal(country().rules, digits);
      final national = parsed.national;
      final target = CscPhoneCountry.fromRules(parsed.rules);
      final carriesCode =
          digits.endsWith(national) &&
          digits.length - national.length >= country().dialCode.length &&
          digits != '${country().rules.prefix ?? ''}$national';
      if (carriesCode && (target == country() || onCountry(target))) {
        before -= digits.length - national.length;
        digits = national;
      }
    } else if (digits == oldDigits &&
        newValue.text.length < oldValue.text.length &&
        before > 0) {
      // Deleted a space. Delete the digit before it instead.
      digits = digits.replaceRange(before - 1, before, '');
      before--;
    } else if (limitLength &&
        digits.length > oldDigits.length &&
        digits.length > longestInput(country().rules, digits)) {
      return oldValue;
    }

    final text = textFor(country(), digits, format: format);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: _offsetOf(text, before)),
    );
  }

  static TextEditingValue _plain(String text, int offset) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: offset.clamp(0, text.length)),
  );

  static int _digitsIn(String text) =>
      text.runes.where((rune) => digitOf(rune) != null).length;

  /// Where the cursor goes to have [count] digits before it.
  static int _offsetOf(String text, int count) {
    if (count <= 0) return 0;
    var seen = 0;
    for (var i = 0; i < text.length; i++) {
      if (digitOf(text.codeUnitAt(i)) != null && ++seen == count) return i + 1;
    }
    return text.length;
  }
}
