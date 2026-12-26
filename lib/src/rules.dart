/// How to group the digits of some numbers of a country.
class PhoneFormat {
  /// Creates the format.
  const PhoneFormat(
    this.pattern,
    this.format,
    this.leadingDigits,
    this.template,
    this.prefixRule,
  );

  /// Matches a whole number.
  final String pattern;

  /// The replacement for [pattern].
  final String format;

  /// Matches the start of the numbers this is for. Later ones need more digits.
  final List<String> leadingDigits;

  /// The longest result, with an X for each digit.
  final String? template;

  /// How the trunk prefix goes before the first group, such as `0$1`.
  final String? prefixRule;
}

/// The numbers of one country.
class PhoneRules {
  /// Creates the rules.
  const PhoneRules(
    this.iso2,
    this.index,
    this.dialCode,
    this.general,
    this.lengths, {
    this.mobile,
    this.fixedLine,
    this.other,
    this.prefix,
    this.prefixPattern,
    this.prefixTransform,
    this.leadingDigits,
    required this.example,
    this.isMain = false,
    this.formats = const [],
    this.internationalFormats = const [],
  });

  /// ISO 3166-1 alpha-2 code.
  final String iso2;

  /// Place in the list of all countries.
  final int index;

  /// Country calling code.
  final int dialCode;

  /// Matches anything that looks like a number of this country.
  final String general;

  /// The lengths that numbers have, shortest first.
  final List<int> lengths;

  /// Matches mobile numbers.
  final String? mobile;

  /// Matches fixed-line numbers.
  final String? fixedLine;

  /// Matches toll-free, premium-rate and other special numbers.
  final String? other;

  /// The trunk prefix that people dial within the country, such as 0.
  final String? prefix;

  /// Matches [prefix] and what else may come before a number.
  final String? prefixPattern;

  /// The replacement for [prefixPattern], where it is not just removed.
  final String? prefixTransform;

  /// Matches the start of numbers, where countries share a calling code.
  final String? leadingDigits;

  /// A mobile number to show as an example.
  final String example;

  /// Whether this is the main country of its calling code.
  final bool isMain;

  /// Formats, on the main country of a calling code only.
  final List<PhoneFormat> formats;

  /// Formats for use after the calling code, where they differ.
  final List<PhoneFormat> internationalFormats;
}
