import 'package:csc_phone_field/csc_phone_field.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _outline = OutlineInputBorder();

/// The ways that people decorate their forms.
final _looks = <String, InputDecoration>{
  'plain': const InputDecoration(),
  'plain, hint': const InputDecoration(hintText: 'Phone'),
  'plain, label': const InputDecoration(labelText: 'Phone'),
  'outline': const InputDecoration(border: _outline, hintText: 'Phone'),
  'outline, label': const InputDecoration(border: _outline, labelText: 'Phone'),
  'outline, label always up': const InputDecoration(
    border: _outline,
    labelText: 'Phone',
    floatingLabelBehavior: FloatingLabelBehavior.always,
  ),
  'outline, dense': const InputDecoration(
    border: _outline,
    labelText: 'Phone',
    isDense: true,
  ),
  'filled': const InputDecoration(filled: true, hintText: 'Phone'),
  'filled, label': const InputDecoration(filled: true, labelText: 'Phone'),
  'filled, dense, label': const InputDecoration(
    filled: true,
    labelText: 'Phone',
    isDense: true,
  ),
  'filled, no border, round': InputDecoration(
    filled: true,
    hintText: 'Phone',
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(30),
      borderSide: BorderSide.none,
    ),
  ),
  'tall': const InputDecoration(
    border: _outline,
    labelText: 'Phone',
    contentPadding: EdgeInsets.all(24),
  ),
  'low': const InputDecoration(
    border: _outline,
    hintText: 'Phone',
    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  ),
  'no border at all': const InputDecoration(
    border: InputBorder.none,
    hintText: 'Phone',
  ),
  'helper': const InputDecoration(
    border: _outline,
    labelText: 'Phone',
    helperText: 'We only call about your order',
  ),
  'icon': const InputDecoration(
    icon: Icon(Icons.phone),
    labelText: 'Phone',
    border: _outline,
  ),
  'underline border': const InputDecoration(
    border: UnderlineInputBorder(),
    labelText: 'Phone',
  ),
};

double _baseline(WidgetTester tester, Finder field) {
  final editable = tester.renderObject<RenderBox>(
    find.descendant(of: field, matching: find.byType(EditableText)),
  );
  return editable.localToGlobal(Offset.zero).dy - tester.getTopLeft(field).dy;
}

void main() {
  for (final direction in TextDirection.values) {
    for (final scale in [1.0, 1.6]) {
      for (final MapEntry(key: name, value: look) in _looks.entries) {
        testWidgets('$name matches a text field, $direction, text x$scale', (
          tester,
        ) async {
          for (final text in ['', '501234567']) {
            for (final error in [null, 'Wrong']) {
              await tester.pumpWidget(
                MaterialApp(
                  home: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: Directionality(
                      textDirection: direction,
                      child: Scaffold(
                        body: ListView(
                          key: ValueKey('$text$error'),
                          children: [
                            TextFormField(
                              initialValue: text,
                              decoration: look,
                              forceErrorText: error,
                            ),
                            CscPhoneField(
                              initialCountry: 'AE',
                              initialNumber: text,
                              decoration: look,
                              forceErrorText: error,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              final theirs = find.byType(TextFormField);
              final ours = find.byType(CscPhoneField);
              expect(
                tester.getSize(ours),
                tester.getSize(theirs),
                reason: 'size with "$text", $error',
              );
              expect(
                _baseline(tester, ours),
                moreOrLessEquals(_baseline(tester, theirs), epsilon: 0.6),
                reason: 'line with "$text", $error',
              );
              // The calling code is on the line of the number, and before it.
              final code = tester.renderObject<RenderParagraph>(
                find.textContaining('+971'),
              );
              final number = tester.getRect(
                find.descendant(of: ours, matching: find.byType(EditableText)),
              );
              final box = code.localToGlobal(Offset.zero) & code.size;
              if (scale == 1) {
                expect(
                  box.center.dy,
                  moreOrLessEquals(number.center.dy, epsilon: 1.1),
                  reason: 'code with "$text", $error',
                );
              }
              expect(box.right, lessThanOrEqualTo(number.left + 0.1));
              // The flag starts where the text of the other field does.
              if (direction == TextDirection.ltr) {
                expect(
                  tester.getTopLeft(find.byType(CscFlag)).dx,
                  tester
                      .getTopLeft(
                        find.descendant(
                          of: theirs,
                          matching: find.byType(EditableText),
                        ),
                      )
                      .dx,
                );
              }
            }
          }
        });
      }
    }
  }

  for (final look in ['outline, label', 'filled, label', 'outline, dense']) {
    testWidgets('two fields are equally high: $look', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CscPhoneField(
              initialCountry: 'AE',
              decoration: _looks[look]!,
              layoutBuilder: (context, parts) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 140, child: parts.country),
                  Expanded(child: parts.number),
                ],
              ),
            ),
          ),
        ),
      );
      final sizes = [
        for (final element in find.byType(InputDecorator).evaluate())
          element.size!.height,
      ];
      expect(sizes, hasLength(2));
      expect(sizes.first, sizes.last);
    });
  }
}
