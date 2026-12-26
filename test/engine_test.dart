import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:csc_phone_field/csc_phone_field.dart';
import 'package:csc_phone_field/src/engine.dart' show formatTyped;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('agrees with libphonenumber', () {
    final cases =
        jsonDecode(File('test/fixtures/numbers.json').readAsStringSync())
            as List<dynamic>;
    final wrong = <String>[];
    var compared = 0;
    for (final row in cases.cast<List<dynamic>>()) {
      final [region, input, e164, valid, owner, type, international, national] =
          row;
      final country = CscPhoneCountry.parse(region as String);
      // Some countries dial something else than 00 to call abroad, such as 011.
      // Only a phone needs to know that.
      if (!(e164 as String).startsWith('+${country.dialCode}')) continue;
      compared++;
      final number = CscPhoneNumber.parse(input as String, country: country);
      void check(String what, Object? actual, Object? expected) {
        if (actual != expected) {
          wrong.add('$region $input $what: $actual, not $expected');
        }
      }

      check('e164', number.e164, e164);
      check('valid', number.isValid, valid);
      check('type', number.type.name, type);
      check('international', number.international, international);
      check('national', number.national, national);
      if (valid as bool) {
        final parsed = CscPhoneNumber.parse(e164);
        check('country', parsed.country.iso2, owner);
        check('round trip', parsed.e164, e164);
      }
    }
    expect(compared, greaterThan(5000));
    expect(wrong.take(30), isEmpty, reason: '${wrong.length} differences');
  });

  // Each of these was reported as wrong for another package.
  for (final (country, number) in [
    ('IT', '+39 312 345 6789'),
    ('GB', '+44 7400 123456'),
    ('BJ', '+229 01 97 00 00 00'),
    ('AR', '+54 9 11 2345 6789'),
    ('AR', '+54 11 2345 6789'),
    ('KE', '+254 712 123456'),
    ('NA', '+264 81 123 4567'),
    ('MG', '+261 34 15 452 53'),
    ('SO', '+252 61 5123456'),
    ('AT', '+43 664 1234567'),
    ('DJ', '+253 77 83 10 01'),
    ('CI', '+225 01 23 45 67 89'),
    ('MA', '+212 650 123456'),
    ('XK', '+383 43 201 234'),
    ('US', '+1 324 555 0123'),
  ]) {
    test('$number is right for $country', () {
      final parsed = CscPhoneNumber.parse(number);
      expect(parsed.country.iso2, country);
      expect(parsed.isValid, isTrue);
    });
  }

  test('a number may start with the digits of its calling code', () {
    final number = CscPhoneNumber.parse(
      '6012345678',
      country: CscPhoneCountry.parse('IN'),
    );
    expect(number.nationalNumber, '6012345678');
    final malaysia = CscPhoneCountry.parse('MY');
    expect(
      CscPhoneNumber.parse('+6060123456', country: malaysia).nationalNumber,
      '60123456',
    );
  });

  test('typing groups the digits of every example without losing any', () {
    for (final country in CscPhoneCountry.values) {
      final digits = country.exampleNumber.replaceAll(RegExp(r'\D'), '');
      for (var i = 1; i <= digits.length; i++) {
        final typed = digits.substring(0, i);
        expect(
          formatTyped(country.rules, typed).replaceAll(RegExp(r'\D'), ''),
          typed,
          reason: country.iso2,
        );
      }
      expect(
        CscPhoneNumber(country, digits).isValid,
        isTrue,
        reason: country.iso2,
      );
      for (final language in CscPhoneCountry.languages) {
        expect(country.nameIn(Locale(language)), isNotEmpty);
      }
    }
  });

  test('names follow the whole locale', () {
    final germany = CscPhoneCountry.parse('DE');
    expect(germany.nameIn(const Locale('pt', 'BR')), 'Alemanha');
    expect(germany.nameIn(const Locale('zh', 'TW')), '德國');
    expect(germany.nameIn(const Locale('zh', 'CN')), '德国');
    expect(
      germany.nameIn(
        const Locale.fromSubtags(languageCode: 'sr', scriptCode: 'Latn'),
      ),
      isNotEmpty,
    );
    expect(germany.nameIn(const Locale('xx')), 'Germany');
  });
}
