import 'package:csc_phone_field/csc_phone_field.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget field, {
  Locale locale = const Locale('en'),
}) => tester.pumpWidget(
  MaterialApp(
    locale: locale,
    supportedLocales: const [Locale('en'), Locale('ar'), Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(
      body: Center(child: SizedBox(width: 380, child: field)),
    ),
  ),
);

final _editable = find.byType(EditableText).first;

String _shown(WidgetTester tester) =>
    tester.widget<EditableText>(_editable).controller.text;

Future<void> _pick(WidgetTester tester, String from, String search) async {
  await tester.tap(find.text(from));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, search);
  await tester.pump();
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

/// Types one character at a time, as a person does.
Future<void> _type(WidgetTester tester, String text) async {
  await tester.showKeyboard(_editable);
  for (final char in text.split('')) {
    final value = tester.widget<EditableText>(_editable).controller.value;
    final at = value.selection.isValid
        ? value.selection.end
        : value.text.length;
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: value.text.replaceRange(at, at, char),
        selection: TextSelection.collapsed(offset: at + 1),
      ),
    );
    await tester.pump();
  }
}

Future<void> _backspace(WidgetTester tester) async {
  final value = tester.widget<EditableText>(_editable).controller.value;
  final at = value.selection.end;
  tester.testTextInput.updateEditingValue(
    TextEditingValue(
      text: value.text.replaceRange(at - 1, at, ''),
      selection: TextSelection.collapsed(offset: at - 1),
    ),
  );
  await tester.pump();
}

void main() {
  group('typing', () {
    testWidgets('groups the digits and reports the number', (tester) async {
      final numbers = <CscPhoneNumber>[];
      await _pump(
        tester,
        CscPhoneField(initialCountry: 'AE', onChanged: numbers.add),
      );
      await _type(tester, '501234567');
      expect(_shown(tester), '50 123 4567');
      expect(numbers.last.e164, '+971501234567');
      expect(numbers.last.isValid, isTrue);
      expect(numbers, hasLength(9));
    });

    testWidgets('accepts the 0 that people dial at home', (tester) async {
      CscPhoneNumber? number;
      await _pump(
        tester,
        CscPhoneField(initialCountry: 'AE', onChanged: (n) => number = n),
      );
      await _type(tester, '0501234567');
      expect(_shown(tester), '050 123 4567');
      expect(number!.e164, '+971501234567');
    });

    testWidgets('keeps the cursor in place when editing in the middle', (
      tester,
    ) async {
      await _pump(
        tester,
        CscPhoneField(initialCountry: 'AE', initialNumber: '50123456'),
      );
      await tester.showKeyboard(_editable);
      final controller = tester.widget<EditableText>(_editable).controller;
      controller.selection = const TextSelection.collapsed(offset: 4);
      expect(controller.text, '50 123 456');
      await _type(tester, '9');
      expect(controller.text, '50 192 3456');
      expect(controller.selection.end, 5);
      await _backspace(tester);
      expect(controller.text, '50 123 456');
      expect(controller.selection.end, 4);
    });

    testWidgets('backspace on a space deletes the digit before it', (
      tester,
    ) async {
      await _pump(
        tester,
        CscPhoneField(initialCountry: 'AE', initialNumber: '501234567'),
      );
      await tester.showKeyboard(_editable);
      final controller = tester.widget<EditableText>(_editable).controller;
      controller.selection = const TextSelection.collapsed(offset: 3);
      await _backspace(tester);
      expect(controller.text.replaceAll(' ', ''), '51234567');
    });

    testWidgets('stops at the longest number', (tester) async {
      await _pump(tester, CscPhoneField(initialCountry: 'IN'));
      await _type(tester, '98765432101234567');
      expect(_shown(tester).replaceAll(' ', '').length, lessThanOrEqualTo(13));
      await _pump(
        tester,
        CscPhoneField(key: UniqueKey(), initialCountry: 'US'),
      );
      await _type(tester, '20155501239');
      expect(_shown(tester), '201-555-0123');
    });

    testWidgets('reads Arabic and Persian digits', (tester) async {
      CscPhoneNumber? number;
      await _pump(
        tester,
        CscPhoneField(initialCountry: 'EG', onChanged: (n) => number = n),
      );
      await _type(tester, '١٠٠١٢٣٤٥٦٧');
      expect(number!.e164, '+201001234567');
      expect(number!.isValid, isTrue);
    });

    testWidgets('your formatters run too, and the number is complete', (
      tester,
    ) async {
      CscPhoneNumber? number;
      await _pump(
        tester,
        CscPhoneField(
          initialCountry: 'AE',
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (n) => number = n,
        ),
      );
      await _type(tester, '501234567');
      expect(number!.e164, '+971501234567');
    });
  });

  group('a number with its calling code', () {
    testWidgets('selects the country when pasted', (tester) async {
      CscPhoneCountry? country;
      CscPhoneNumber? number;
      await _pump(
        tester,
        CscPhoneField(
          initialCountry: 'AE',
          onCountryChanged: (c) => country = c,
          onChanged: (n) => number = n,
        ),
      );
      await tester.enterText(_editable, '+39 312 345 6789');
      await tester.pump();
      expect(country!.iso2, 'IT');
      expect(number!.e164, '+393123456789');
      expect(find.text('+39'), findsOneWidget);
      expect(_shown(tester), '312 345 6789');
    });

    testWidgets('selects the country while it is typed', (tester) async {
      CscPhoneNumber? number;
      await _pump(
        tester,
        CscPhoneField(initialCountry: 'US', onChanged: (n) => number = n),
      );
      await _type(tester, '+97');
      expect(_shown(tester), '+97');
      await _type(tester, '1501234567');
      expect(_shown(tester), '50 123 4567');
      expect(number!.e164, '+971501234567');
    });

    testWidgets('is right when the text stays the same', (tester) async {
      CscPhoneNumber? number;
      await _pump(
        tester,
        CscPhoneField(
          initialCountry: 'GB',
          initialNumber: '+447911123456',
          onChanged: (n) => number = n,
        ),
      );
      final text = _shown(tester);
      await tester.enterText(_editable, '+39 $text');
      await tester.pump();
      await tester.pump();
      expect(number!.country.iso2, 'IT');
    });

    testWidgets('is filled in by iOS without the plus', (tester) async {
      CscPhoneNumber? number;
      await _pump(
        tester,
        CscPhoneField(initialCountry: 'AE', onChanged: (n) => number = n),
      );
      await tester.enterText(_editable, '971501234567');
      await tester.pump();
      expect(number!.e164, '+971501234567');
      expect(_shown(tester), '50 123 4567');
    });

    testWidgets('does not change a locked country', (tester) async {
      CscPhoneNumber? number;
      await _pump(
        tester,
        CscPhoneField(
          initialCountry: 'AE',
          lockCountry: true,
          isRequired: true,
          autovalidateMode: AutovalidateMode.always,
          onChanged: (n) => number = n,
        ),
      );
      await tester.enterText(_editable, '+393123456789');
      await tester.pump();
      expect(number!.country.iso2, 'AE');
      expect(number!.isValid, isFalse);
      expect(find.text('Enter a valid phone number'), findsOneWidget);
      await tester.enterText(_editable, '+971501234567');
      await tester.pump();
      expect(number!.e164, '+971501234567');
    });
  });

  group('validation', () {
    testWidgets('works on submit, before anybody touched the field', (
      tester,
    ) async {
      final form = GlobalKey<FormState>();
      CscPhoneNumber? saved;
      await _pump(
        tester,
        Form(
          key: form,
          child: CscPhoneField(
            initialCountry: 'AE',
            isRequired: true,
            onSaved: (n) => saved = n,
          ),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Enter a phone number'), findsOneWidget);
      await tester.enterText(_editable, '50123');
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Enter a valid phone number'), findsOneWidget);
      await tester.enterText(_editable, '501234567');
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      expect(saved!.e164, '+971501234567');
      form.currentState!.reset();
      await tester.pump();
      expect(_shown(tester), isEmpty);
    });

    testWidgets('is optional by default, and yours if you give one', (
      tester,
    ) async {
      final form = GlobalKey<FormState>();
      await _pump(
        tester,
        Form(
          key: form,
          child: CscPhoneField(initialCountry: 'AE'),
        ),
      );
      expect(form.currentState!.validate(), isTrue);
      await _pump(
        tester,
        Form(
          key: form,
          child: CscPhoneField(
            initialCountry: 'AE',
            validator: (n) => n.isEmpty ? 'Phone please' : null,
          ),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Phone please'), findsOneWidget);
    });

    testWidgets('can ask for a mobile number', (tester) async {
      final form = GlobalKey<FormState>();
      await _pump(
        tester,
        Form(
          key: form,
          child: CscPhoneField(initialNumber: '+97142345678', mobileOnly: true),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
    });

    testWidgets('checks again after a change of country', (tester) async {
      await _pump(
        tester,
        CscPhoneField(
          initialNumber: '+971501234567',
          autovalidateMode: AutovalidateMode.always,
        ),
      );
      expect(find.text('Enter a valid phone number'), findsNothing);
      await _pick(tester, '+971', 'Norway');
      expect(find.text('Enter a valid phone number'), findsOneWidget);
    });

    testWidgets('speaks the language of the app', (tester) async {
      await _pump(
        tester,
        CscPhoneField(
          initialCountry: 'AE',
          isRequired: true,
          autovalidateMode: AutovalidateMode.always,
        ),
        locale: const Locale('ar'),
      );
      await tester.pump();
      expect(find.text('أدخل رقم الهاتف'), findsOneWidget);
    });
  });

  group('country', () {
    testWidgets('is picked from the list, and calls back', (tester) async {
      final countries = <String>[];
      CscPhoneNumber? number;
      await _pump(
        tester,
        CscPhoneField(
          initialNumber: '+971501234567',
          onCountryChanged: (c) => countries.add(c.iso2),
          onChanged: (n) => number = n,
        ),
      );
      await _pick(tester, '+971', 'saudi');
      expect(countries, ['SA']);
      expect(number!.e164, '+966501234567');
      expect(find.text('+966'), findsOneWidget);
      // Ready to go on typing.
      expect(tester.widget<EditableText>(_editable).focusNode.hasFocus, isTrue);
    });

    testWidgets('can start as ISO code, calling code or later', (tester) async {
      for (final (given, dial) in [
        ('IT', '+39'),
        ('it', '+39'),
        ('+91', '+91'),
        ('33', '+33'),
      ]) {
        await _pump(
          tester,
          CscPhoneField(key: UniqueKey(), initialCountry: given),
        );
        expect(find.text(dial), findsOneWidget);
      }
      await _pump(tester, CscPhoneField(initialCountry: 'US'));
      await _pump(tester, CscPhoneField(initialCountry: 'KE'));
      expect(find.text('+254'), findsOneWidget);
      // Not once somebody typed.
      await tester.enterText(_editable, '712');
      await _pump(tester, CscPhoneField(initialCountry: 'US'));
      expect(find.text('+254'), findsOneWidget);
    });

    testWidgets('has no button if there is no choice', (tester) async {
      for (final field in [
        CscPhoneField(key: UniqueKey(), countries: const ['AE']),
        CscPhoneField(
          key: UniqueKey(),
          initialCountry: 'AE',
          lockCountry: true,
        ),
        CscPhoneField(key: UniqueKey(), initialCountry: 'AE', readOnly: true),
        CscPhoneField(key: UniqueKey(), initialCountry: 'AE', enabled: false),
      ]) {
        await _pump(tester, field);
        expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
        await tester.tap(find.text('+971'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(Dialog), findsNothing);
        expect(find.byType(TextField), findsOneWidget);
      }
    });

    testWidgets('list has favorites, filters, and no search for a few', (
      tester,
    ) async {
      await _pump(
        tester,
        CscPhoneField(
          initialCountry: 'AE',
          countries: const ['AE', 'SA', 'EG', 'JO'],
          excludedCountries: const ['JO'],
          favoriteCountries: const ['SA'],
        ),
      );
      await tester.tap(find.text('+971'));
      await tester.pumpAndSettle();
      expect(find.text('Saudi Arabia'), findsNWidgets(2));
      expect(find.text('Jordan'), findsNothing);
      expect(find.byIcon(Icons.search), findsNothing);
    });

    testWidgets('names are in Brazilian Portuguese', (tester) async {
      await _pump(
        tester,
        CscPhoneField(initialCountry: 'DE'),
        locale: const Locale('pt', 'BR'),
      );
      await tester.tap(find.text('+49'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'aleman');
      await tester.pump();
      expect(find.text('Alemanha'), findsOneWidget);
    });

    testWidgets('list fits next to a keyboard in landscape', (tester) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final mode in CscCountryPickerMode.values) {
        await _pump(
          tester,
          CscPhoneField(
            key: UniqueKey(),
            initialCountry: 'AE',
            pickerStyle: CscCountryPickerStyle(mode: mode),
          ),
        );
        await tester.tap(find.text('+971'));
        await tester.pumpAndSettle();
        tester.view.viewInsets = const FakeViewPadding(bottom: 230);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pumpAndSettle();
      }
    });

    testWidgets('the highlight stays inside the list when it scrolls', (
      tester,
    ) async {
      for (final mode in [
        CscCountryPickerMode.dialog,
        CscCountryPickerMode.bottomSheet,
      ]) {
        final screen = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: screen,
            child: MaterialApp(
              home: Scaffold(
                body: CscPhoneField(
                  key: UniqueKey(),
                  initialCountry: 'AF',
                  pickerStyle: CscCountryPickerStyle(mode: mode),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('+93'));
        await tester.pumpAndSettle();
        final search = tester.getRect(find.byType(TextField).last);
        // Left of the search box, where only the background shows.
        final spot = Offset(search.left - 8, search.center.dy);
        Future<int> color() async {
          final boundary =
              screen.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          return (await tester.runAsync(() async {
            final image = await boundary.toImage();
            final bytes = (await image.toByteData())!;
            final at = (spot.dy.round() * image.width + spot.dx.round()) * 4;
            image.dispose();
            return bytes.getUint32(at);
          }))!;
        }

        final before = await color();
        final list = tester.widget<ListView>(find.byType(ListView));
        final top = tester.getTopLeft(find.byType(ListView)).dy;
        list.controller!.jumpTo(top - search.center.dy + 24);
        await tester.pumpAndSettle();
        expect(await color(), before, reason: mode.name);
        Navigator.of(tester.element(find.byType(ListView))).pop();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('your own list works', (tester) async {
      await _pump(
        tester,
        CscPhoneField(
          initialCountry: 'AE',
          chooseCountry: (context, countries, selected) async =>
              CscPhoneCountry.parse('IT'),
        ),
      );
      await tester.tap(find.text('+971'));
      await tester.pumpAndSettle();
      expect(find.text('+39'), findsOneWidget);
    });
  });

  group('controller', () {
    testWidgets('reads and changes the field', (tester) async {
      final controller = CscPhoneController(country: '+971');
      addTearDown(controller.dispose);
      await _pump(tester, CscPhoneField(controller: controller));
      expect(controller.parse('050 123 4567'), isTrue);
      await tester.pump();
      expect(_shown(tester), '50 123 4567');
      controller.country = CscPhoneCountry.parse('SA');
      await tester.pump();
      expect(find.text('+966'), findsOneWidget);
      await tester.enterText(_editable, '+393123456789');
      expect(controller.value.e164, '+393123456789');
      controller.clear();
      await tester.pump();
      expect(_shown(tester), isEmpty);
      expect(controller.parse('hello'), isFalse);
    });

    testWidgets('can be swapped', (tester) async {
      final a = CscPhoneController(country: 'AE');
      final b = CscPhoneController(country: 'IT');
      addTearDown(a.dispose);
      addTearDown(b.dispose);
      await _pump(tester, CscPhoneField(controller: a));
      await _pump(tester, CscPhoneField(controller: b));
      expect(find.text('+39'), findsOneWidget);
      a.country = CscPhoneCountry.parse('US');
      await tester.pump();
      expect(find.text('+39'), findsOneWidget);
      await _pump(tester, CscPhoneField());
      expect(find.text('+39'), findsOneWidget);
    });
  });

  testWidgets('keyboard "next" goes to the number, not to the button', (
    tester,
  ) async {
    await _pump(
      tester,
      Column(
        children: [
          const TextField(textInputAction: TextInputAction.next),
          CscPhoneField(initialCountry: 'AE'),
        ],
      ),
    );
    await tester.showKeyboard(find.byType(EditableText).first);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).last)
          .focusNode
          .hasFocus,
      isTrue,
    );
  });

  testWidgets('says what it is to a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, CscPhoneField(initialCountry: 'AE'));
    expect(
      tester.getSemantics(find.text('+971')),
      isSemantics(
        label: 'Country',
        value: 'United Arab Emirates, +971',
        isButton: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('works in an app that does not use material_ui', (tester) async {
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFFFFFFFF),
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        ),
        home: Center(child: CscPhoneField(initialCountry: 'AE')),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('+971'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Afghanistan'), findsOneWidget);
  });
}
