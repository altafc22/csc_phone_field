import 'package:flutter/foundation.dart';

import 'country.dart';
import 'phone_number.dart';

/// Reads and changes the number of a `CscPhoneField` from code.
///
/// Dispose of it when the widget that created it goes away.
class CscPhoneController extends ValueNotifier<CscPhoneNumber> {
  /// Creates a controller for an empty field, or one that holds [number].
  ///
  /// [country] is an ISO code such as `AE`, or a calling code such as `+971`.
  CscPhoneController({String country = 'US', CscPhoneNumber? number})
    : super(number ?? CscPhoneNumber(CscPhoneCountry.parse(country), ''));

  /// The country.
  CscPhoneCountry get country => value.country;

  /// Changes the country and keeps the digits.
  set country(CscPhoneCountry country) =>
      value = CscPhoneNumber(country, value.nationalNumber);

  /// Changes the number to [text], which may be in any common form. Returns
  /// false, and changes nothing, if there is no number in it.
  ///
  /// Without a plus sign, the country stays as it is.
  bool parse(String text) {
    final number = CscPhoneNumber.tryParse(text, country: country);
    if (number == null) return false;
    value = number;
    return true;
  }

  /// Removes the digits and keeps the country.
  void clear() => value = CscPhoneNumber(country, '');
}
