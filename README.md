# csc_phone_field: international phone number field for Flutter

[![pub](https://img.shields.io/pub/v/csc_phone_field.svg)](https://pub.dev/packages/csc_phone_field)
[![points](https://img.shields.io/pub/points/csc_phone_field)](https://pub.dev/packages/csc_phone_field/score)

A phone number input for sign-up, login, OTP and checkout forms, with a country
code picker, flags, formatting and validation. It is a real text form field, so
it looks like the other fields of your app, whatever their design.

| Your design | Country list | Two fields | Arabic, dark |
| --- | --- | --- | --- |
| ![Phone fields below text fields with the same look](https://raw.githubusercontent.com/altafc22/csc_phone_field/main/screenshot/styles.png) | ![Searching the list of countries](https://raw.githubusercontent.com/altafc22/csc_phone_field/main/screenshot/countries.png) | ![Country and number as two fields](https://raw.githubusercontent.com/altafc22/csc_phone_field/main/screenshot/layouts.png) | ![Arabic with a dark theme](https://raw.githubusercontent.com/altafc22/csc_phone_field/main/screenshot/arabic_dark.png) |

- **Looks like your fields.** Takes your `InputDecoration` and your theme. Same
  height, same label, same line of text.
- **Right numbers.** Validates 245 countries and territories by the rules of
  Google's libphonenumber, and is tested against it with 5,000 numbers.
- **Easy to type.** Groups the digits, keeps the cursor in place, and accepts
  pasted numbers, a leading 0, and Arabic, Persian and Hindi digits.
- **Flags on every platform**, also on Windows and the web. Works offline.
- Country names in 43 languages, right-to-left layout, dark mode, screen readers.
- Plain Dart, with no native code. Depends on `material_ui` only.

## Getting started

```sh
flutter pub add csc_phone_field
```

```dart
import 'package:csc_phone_field/csc_phone_field.dart';
```

```dart
CscPhoneField(
  initialCountry: 'AE', // or '+971'; without it, the country of the device
  decoration: const InputDecoration(labelText: 'Phone number'),
  onChanged: (number) {
    print(number.e164); // +971501234567, to store
    print(number.international); // +971 50 123 4567, to show
    print(number.isValid); // true
  },
)
```

## Phone number validation in a form

It validates, saves and resets with the other fields, also if nobody touched it.

```dart
Form(
  key: formKey,
  child: CscPhoneField(
    isRequired: true,
    onSaved: (number) => phone = number.e164,
  ),
)
```

An optional field accepts an empty number. Add `mobileOnly: true` to refuse
landlines. For rules and messages of your own, give a `validator`:

```dart
CscPhoneField(
  validator: (number) {
    if (number.isEmpty) return 'We need your number for the delivery';
    if (!number.isValid) return 'This is not a number in ${number.country.name}';
    return null;
  },
)
```

## Make it yours

**Decoration.** Whatever you give to a `TextField` works here: borders, fill,
padding, `isDense`, icons, helper text. If your app has an
`InputDecorationTheme`, there is nothing to do.

**The country code and flag.**

```dart
CscPhoneField(
  countryButtonStyle: CscCountryButtonStyle(
    flagBuilder: (context, country) => CscFlag.circle(country, size: 22),
    showDialCode: true,
    icon: const Icon(Icons.expand_more),
    divider: const SizedBox(height: 24, child: VerticalDivider()),
  ),
)
```

Move it with `countryPosition`: `start`, `end` or `hidden`. Or draw all of it:

```dart
CscPhoneField(
  countryButtonBuilder: (context, details) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Text('${details.country.iso2} +${details.country.dialCode}'),
  ),
)
```

**Two fields.** Place the country and the number where you want them:

```dart
CscPhoneField(
  decoration: const InputDecoration(
    labelText: 'Phone',
    border: OutlineInputBorder(),
  ),
  layoutBuilder: (context, parts) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(width: 136, child: parts.country),
      const SizedBox(width: 12),
      Expanded(child: parts.number),
    ],
  ),
)
```

**The country code picker.** It is a bottom sheet on phones and a dialog on wide
windows. Both follow your theme.

```dart
CscPhoneField(
  countries: const ['AE', 'SA', 'EG', 'IN'], // only these
  favoriteCountries: const ['AE'], // first
  pickerStyle: const CscCountryPickerStyle(
    mode: CscCountryPickerMode.bottomSheet,
    title: 'Where is your phone from?',
    backgroundColor: Colors.white,
    nameStyle: TextStyle(fontSize: 15),
  ),
)
```

Draw the rows with `itemBuilder`, or open a list of your own with
`chooseCountry`. To use the list elsewhere, call `showCscCountryPicker`.

## Common questions

**How do I lock the country code?** Use `lockCountry: true`, or give only one in
`countries`. The arrow goes away, and the button does nothing.

**How do I change the field from code?** With a controller:

```dart
final controller = CscPhoneController(country: 'AE');

controller.parse('+39 312 345 6789'); // also selects Italy
controller.country = CscPhoneCountry.parse('SA');
print(controller.value.e164);
controller.clear();
```

**The country comes from my server later.** Rebuild with the new
`initialCountry`. The field takes it over if the user has not started yet.

**How do I parse, format or validate a phone number without the field?**

```dart
final number = CscPhoneNumber.tryParse('+971 50 123 4567');
print(number?.type); // CscPhoneType.mobile
print(number?.national); // 050 123 4567
```

**How do I change the words?** They follow the language of the app, in 19
languages. For others:

```dart
CscPhoneField(
  texts: const CscPhoneTexts(
    country: 'Nchi',
    search: 'Tafuta',
    noResults: 'Hakuna matokeo',
    required: 'Weka namba ya simu',
    invalid: 'Namba si sahihi',
  ),
)
```

**Does it tell whether a number is in use?** No. It checks the length and the
ranges that a country uses. Send a code by SMS to be sure.

## Coming from intl_phone_field

| intl_phone_field | csc_phone_field |
| --- | --- |
| `initialCountryCode: 'IT'` | `initialCountry: 'IT'` or `'+39'` |
| `initialValue` | `initialNumber` |
| `phone.completeNumber` | `number.e164` |
| `phone.number` | `number.nationalNumber` |
| `phone.countryISOCode` | `number.country.iso2` |
| `disableLengthCheck: true` | `limitLength: false` and your own `validator` |
| `showDropdownIcon`, `flagsButtonPadding` | `countryButtonStyle` |
| `pickerDialogStyle` | `pickerStyle` |
| `languageCode: 'pt_BR'` | `locale`, or nothing: it follows the app |

## Also see

[csc_picker](https://pub.dev/packages/csc_picker) picks a country, state and
city, for the rest of the address form.

## Data

Number rules from [libphonenumber](https://github.com/google/libphonenumber),
country names from [Unicode CLDR](https://cldr.unicode.org), flags from
[flag-icons](https://github.com/lipis/flag-icons). See
[DATA_LICENSE.md](DATA_LICENSE.md).
