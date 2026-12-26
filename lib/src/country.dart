import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

import 'engine.dart';
import 'names.g.dart';
import 'rules.dart';
import 'rules.g.dart';

/// A country with its calling code.
@immutable
class CscPhoneCountry {
  const CscPhoneCountry._(this.rules);

  /// Wraps [rules].
  @internal
  factory CscPhoneCountry.fromRules(PhoneRules rules) => values[rules.index];

  /// Every country and territory that has phone numbers, by ISO code.
  static final List<CscPhoneCountry> values = List.unmodifiable([
    for (final rules in phoneRules) CscPhoneCountry._(rules),
  ]);

  /// The country that [text] stands for: an ISO code such as `AE`, or a calling
  /// code such as `+971` or `971`. Null if there is none.
  ///
  /// For a calling code that countries share, this is the largest of them.
  static CscPhoneCountry? tryParse(String text) {
    final code = text.trim().toUpperCase();
    var rules = rulesOf(code);
    if (rules == null) {
      final dialCode = int.tryParse(code.replaceFirst(RegExp(r'^(\+|00)'), ''));
      if (dialCode != null) rules = rulesOfDialCode(dialCode).firstOrNull;
    }
    return rules == null ? null : values[rules.index];
  }

  /// The country that [text] stands for. See [tryParse].
  static CscPhoneCountry parse(String text) =>
      tryParse(text) ?? (throw ArgumentError.value(text, 'text', 'No country'));

  /// Internal data.
  @internal
  final PhoneRules rules;

  /// ISO 3166-1 alpha-2 code, such as `AE`.
  String get iso2 => rules.iso2;

  /// Calling code without a plus sign, such as `971`.
  String get dialCode => '${rules.dialCode}';

  /// The name in English.
  String get name => _names('en')[rules.index];

  /// The name in the language of [locale], or in English if it is not there.
  String nameIn(Locale locale) => _names(_language(locale))[rules.index];

  /// The flag as an emoji. Windows shows two letters instead.
  String get flagEmoji => String.fromCharCodes([
    for (final unit in iso2.codeUnits) 0x1F1E6 + unit - 0x41,
  ]);

  /// A mobile number of the country, grouped as people read it, to show as an
  /// example.
  String get exampleNumber =>
      formatNational(rules, rules.example, international: true);

  /// The languages that [nameIn] knows.
  static Iterable<String> get languages => countryNames.keys;

  static final Map<String, List<String>> _split = {};

  static List<String> _names(String language) =>
      _split.putIfAbsent(language, () => countryNames[language]!.split('|'));

  static String _language(Locale locale) {
    var language = locale.languageCode.toLowerCase();
    if (language == 'no') language = 'nb';
    if (language == 'iw') language = 'he';
    if (language == 'in') language = 'id';
    final country = locale.countryCode?.toUpperCase();
    if (language == 'zh') {
      final isTraditional =
          locale.scriptCode == 'Hant' ||
          (locale.scriptCode == null &&
              const {'TW', 'HK', 'MO'}.contains(country));
      return isTraditional ? 'zh_Hant' : 'zh';
    }
    if (countryNames.containsKey('${language}_$country')) {
      return '${language}_$country';
    }
    return countryNames.containsKey(language) ? language : 'en';
  }

  @override
  bool operator ==(Object other) =>
      other is CscPhoneCountry && other.iso2 == iso2;

  @override
  int get hashCode => iso2.hashCode;

  @override
  String toString() => iso2;
}
