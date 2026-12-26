import 'dart:math' as math;

import 'rules.dart';
import 'rules.g.dart';

/// What a phone number is for.
enum CscPhoneType {
  /// A mobile phone.
  mobile,

  /// A landline.
  fixedLine,

  /// Either one: some countries, such as the United States, do not tell them
  /// apart by number.
  fixedLineOrMobile,

  /// Toll-free, premium-rate, internet and other special numbers.
  other,

  /// Not a valid number.
  unknown,
}

final Map<String, PhoneRules> _byIso = {
  for (final rules in phoneRules) rules.iso2: rules,
};

final Map<int, List<PhoneRules>> _byDialCode = () {
  final map = <int, List<PhoneRules>>{};
  for (final rules in phoneRules) {
    final list = map.putIfAbsent(rules.dialCode, () => []);
    rules.isMain ? list.insert(0, rules) : list.add(rules);
  }
  return map;
}();

final Map<String, RegExp> _patterns = {};

RegExp _pattern(String source) =>
    _patterns.putIfAbsent(source, () => RegExp('^(?:$source)'));

bool _startsWith(String? source, String digits) =>
    source != null && _pattern(source).matchAsPrefix(digits) != null;

final Map<String, RegExp> _wholePatterns = {};

RegExp _whole(String source) =>
    _wholePatterns.putIfAbsent(source, () => RegExp('^(?:$source)\$'));

bool _matches(String? source, String digits) =>
    source != null && _whole(source).hasMatch(digits);

/// The rules of the country with this ISO code, in capitals.
PhoneRules? rulesOf(String iso2) => _byIso[iso2];

/// The countries with this calling code, the main one first.
List<PhoneRules> rulesOfDialCode(int dialCode) =>
    _byDialCode[dialCode] ?? const [];

/// Digits of a phone number as a person typed them.
class TypedDigits {
  /// Creates the digits.
  const TypedDigits(this.digits, {required this.isInternational});

  /// Reads the digits of any script from [text], up to an extension.
  factory TypedDigits.read(String text) {
    final buffer = StringBuffer();
    var plus = false;
    for (final rune in text.runes) {
      if (digitOf(rune) case final digit?) {
        buffer.write(digit);
      } else if ((rune == 0x2B || rune == 0xFF0B) && buffer.isEmpty) {
        plus = true;
      } else if (buffer.isNotEmpty &&
          (rune == 0x3B || rune == 0x23 || _isLatinLetter(rune))) {
        break;
      }
    }
    return TypedDigits(buffer.toString(), isInternational: plus);
  }

  /// ASCII digits only.
  final String digits;

  /// Whether they came after a plus sign.
  final bool isInternational;

  static bool _isLatinLetter(int rune) {
    final lower = rune | 0x20;
    return lower >= 0x61 && lower <= 0x7A;
  }
}

/// The value of a digit in any of the scripts that phones type, or null.
int? digitOf(int rune) {
  // ASCII, Arabic, Persian, Devanagari, Bengali, Thai, full width.
  for (final zero in const [0x30, 0x660, 0x6F0, 0x966, 0x9E6, 0xE50, 0xFF10]) {
    if (rune >= zero && rune <= zero + 9) return rune - zero;
  }
  return null;
}

/// The calling code that [digits] start with, or null.
int? dialCodeOf(String digits) {
  if (digits.startsWith('0')) return null;
  for (var length = 1; length <= math.min(3, digits.length); length++) {
    final code = int.parse(digits.substring(0, length));
    if (_byDialCode.containsKey(code)) return code;
  }
  return null;
}

/// Removes what people dial before the number within the country, if it is
/// there: "050 123 4567" in the Emirates becomes "501234567".
String withoutPrefix(PhoneRules rules, String digits) {
  final source = rules.prefixPattern;
  if (source == null || digits.isEmpty) return digits;
  final match = _pattern(source).matchAsPrefix(digits);
  if (match == null || match.end == 0) return digits;
  final rest = digits.substring(match.end);
  final transform = rules.prefixTransform;
  final last = match.groupCount == 0 ? null : match.group(match.groupCount);
  final result = transform == null || last == null
      ? rest
      : _fill(transform, match) + rest;
  // Leave a number alone that is right as it is, and wrong without.
  if (_matches(rules.general, digits) && !_matches(rules.general, result)) {
    return digits;
  }
  final length = result.length;
  return rules.lengths.contains(length) || length > rules.lengths.last
      ? result
      : digits;
}

/// What [national] is in the country of [rules].
CscPhoneType typeIn(PhoneRules rules, String national) {
  if (!_matches(rules.general, national)) return CscPhoneType.unknown;
  if (_matches(rules.other, national)) return CscPhoneType.other;
  final mobile = _matches(rules.mobile, national);
  if (_matches(rules.fixedLine, national)) {
    return mobile ? CscPhoneType.fixedLineOrMobile : CscPhoneType.fixedLine;
  }
  return mobile ? CscPhoneType.mobile : CscPhoneType.unknown;
}

/// The country that [national] belongs to, of those with this calling code, or
/// null if it is not a number in any of them.
PhoneRules? ownerOf(int dialCode, String national) {
  final all = rulesOfDialCode(dialCode);
  if (all.length == 1) return all.single;
  for (final rules in all) {
    if (rules.leadingDigits != null) {
      if (_startsWith(rules.leadingDigits, national)) return rules;
    } else if (typeIn(rules, national) != CscPhoneType.unknown) {
      return rules;
    }
  }
  return null;
}

/// What a number is, in whichever country of the calling code it belongs to.
CscPhoneType typeOf(int dialCode, String national) {
  final owner = ownerOf(dialCode, national);
  return owner == null ? CscPhoneType.unknown : typeIn(owner, national);
}

/// A country and the digits after its calling code.
typedef ParsedPhone = ({PhoneRules rules, String national});

/// Reads a number that starts with a calling code, without the plus sign.
ParsedPhone? parseInternational(String digits, {PhoneRules? near}) {
  final code = dialCodeOf(digits);
  if (code == null) return null;
  final main = rulesOfDialCode(code).first;
  final national = withoutPrefix(main, digits.substring('$code'.length));
  final shares = near != null && near.dialCode == code;
  return (
    rules: ownerOf(code, national) ?? (shares ? near : main),
    national: national,
  );
}

/// Reads [digits] typed within the country of [rules].
ParsedPhone parseLocal(PhoneRules rules, String digits) {
  // Most of the world dials 00 before a calling code.
  if (digits.startsWith('00') && !_matches(rules.general, digits)) {
    final parsed = parseInternational(digits.substring(2), near: rules);
    if (parsed != null) return parsed;
  }
  final code = '${rules.dialCode}';
  if (digits.startsWith(code)) {
    // The calling code may be there without a plus sign. It is not if the
    // number is right as it is: +60 60123456 also starts with 60.
    final rest = withoutPrefix(rules, digits.substring(code.length));
    if ((!_matches(rules.general, digits) && _matches(rules.general, rest)) ||
        digits.length > rules.lengths.last) {
      return (rules: rules, national: rest);
    }
  }
  return (rules: rules, national: withoutPrefix(rules, digits));
}

List<PhoneFormat> _formats(PhoneRules rules, {required bool international}) {
  final main = rules.isMain ? rules : rulesOfDialCode(rules.dialCode).first;
  return international && main.internationalFormats.isNotEmpty
      ? main.internationalFormats
      : main.formats;
}

/// Groups the digits of a complete number.
String formatNational(
  PhoneRules rules,
  String national, {
  bool international = false,
}) {
  for (final format in _formats(rules, international: international)) {
    if (format.leadingDigits.isNotEmpty &&
        !_startsWith(format.leadingDigits.last, national)) {
      continue;
    }
    final match = _whole(format.pattern).firstMatch(national);
    if (match == null) continue;
    var replacement = format.format;
    if (format.prefixRule case final rule? when !international) {
      replacement = replacement.replaceFirstMapped(
        _group,
        (group) => rule.replaceAll(r'$1', group[0]!),
      );
    }
    return _fill(replacement, match);
  }
  return national;
}

final _group = RegExp(r'\$(\d)');

String _fill(String replacement, Match match) => replacement.replaceAllMapped(
  _group,
  (group) => match.group(int.parse(group[1]!)) ?? '',
);

/// Groups [digits] while they are being typed after the calling code, with or
/// without the trunk prefix.
String formatTyped(PhoneRules rules, String digits) {
  final prefix = rules.prefix;
  if (prefix != null && digits.startsWith(prefix)) {
    final rest = digits.substring(prefix.length);
    if (prefix == '0' || withoutPrefix(rules, digits) == rest) {
      final grouped = _group3(rules, rest);
      return prefix == '0' ? '0$grouped' : '$prefix $grouped'.trim();
    }
  }
  return _group3(rules, digits);
}

String _group3(PhoneRules rules, String digits) {
  if (digits.length < 3) return digits;
  if (rules.lengths.contains(digits.length)) {
    final full = formatNational(rules, digits, international: true);
    if (full != digits) return full;
  }
  for (final format in _formats(rules, international: true)) {
    final template = format.template;
    if (template == null || 'X'.allMatches(template).length < digits.length) {
      continue;
    }
    final leading = format.leadingDigits;
    if (leading.isNotEmpty &&
        !_startsWith(
          leading[math.min(digits.length - 3, leading.length - 1)],
          digits,
        )) {
      continue;
    }
    final buffer = StringBuffer();
    var next = 0;
    for (var i = 0; i < template.length && next < digits.length; i++) {
      buffer.write(template[i] == 'X' ? digits[next++] : template[i]);
    }
    return buffer.toString();
  }
  return digits;
}

/// The most digits a person can type for a number of this country.
int longestInput(PhoneRules rules, String digits) {
  final prefix = rules.prefix;
  final hasPrefix = prefix != null && digits.startsWith(prefix);
  return rules.lengths.last + (hasPrefix ? prefix.length : 0);
}
