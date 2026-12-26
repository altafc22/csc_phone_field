import 'package:flutter/foundation.dart';

import 'country.dart';
import 'engine.dart';

/// A phone number: a country and the digits after its calling code.
///
/// ```dart
/// final number = CscPhoneNumber.parse('+971 50 123 4567');
/// number.e164; // +971501234567
/// number.isValid; // true
/// number.country.iso2; // AE
/// ```
@immutable
class CscPhoneNumber {
  /// Creates a number from the digits after the calling code.
  const CscPhoneNumber(this.country, this.nationalNumber);

  /// Reads [text], or returns null if it holds no digits or no country.
  ///
  /// The number may have any spacing and digits of any script. [country] is the
  /// country of a number without a plus sign.
  static CscPhoneNumber? tryParse(String text, {CscPhoneCountry? country}) {
    final typed = TypedDigits.read(text);
    if (typed.digits.isEmpty) return null;
    final ParsedPhone? parsed;
    if (typed.isInternational) {
      parsed = parseInternational(typed.digits, near: country?.rules);
    } else if (country != null) {
      parsed = parseLocal(country.rules, typed.digits);
    } else {
      parsed = typed.digits.startsWith('00')
          ? parseInternational(typed.digits.substring(2))
          : null;
    }
    if (parsed == null) return null;
    return CscPhoneNumber(
      CscPhoneCountry.fromRules(parsed.rules),
      parsed.national,
    );
  }

  /// Reads [text] like [tryParse], and throws a [FormatException] where that
  /// returns null.
  static CscPhoneNumber parse(String text, {CscPhoneCountry? country}) =>
      tryParse(text, country: country) ??
      (throw FormatException('Not a phone number with a country', text));

  /// The country.
  final CscPhoneCountry country;

  /// The digits after the calling code, without a leading trunk prefix.
  final String nationalNumber;

  /// Whether there are no digits after the calling code.
  bool get isEmpty => nationalNumber.isEmpty;

  /// Whether there are digits after the calling code.
  bool get isNotEmpty => nationalNumber.isNotEmpty;

  /// What the number is for.
  CscPhoneType get type => typeOf(country.rules.dialCode, nationalNumber);

  /// Whether the number can exist, by the length and the ranges its country
  /// uses. It does not tell whether somebody has it.
  bool get isValid => type != CscPhoneType.unknown;

  /// Whether this is a valid number that can be a mobile phone.
  bool get isMobile =>
      type == CscPhoneType.mobile || type == CscPhoneType.fixedLineOrMobile;

  /// The form to store and to send to a server: `+971501234567`. Empty without
  /// a number.
  String get e164 => isEmpty ? '' : '+${country.dialCode}$nationalNumber';

  /// The form to show to people anywhere: `+971 50 123 4567`.
  String get international => isEmpty
      ? ''
      : '+${country.dialCode} '
            '${formatNational(country.rules, nationalNumber, international: true)}';

  /// The form to show to people in the country: `050 123 4567`.
  String get national => formatNational(country.rules, nationalNumber);

  /// A link that calls the number.
  Uri get uri => Uri(scheme: 'tel', path: e164);

  @override
  bool operator ==(Object other) =>
      other is CscPhoneNumber &&
      other.country == country &&
      other.nationalNumber == nationalNumber;

  @override
  int get hashCode => Object.hash(country, nationalNumber);

  /// The number as [e164].
  @override
  String toString() => e164;
}
