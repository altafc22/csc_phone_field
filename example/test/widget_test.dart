import 'package:csc_phone_field/csc_phone_field.dart';
import 'package:csc_phone_field_example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('the form checks and shows the number', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a phone number'), findsOneWidget);
    await tester.enterText(find.byType(CscPhoneField), '501234567');
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.textContaining('To store: +971501234567'), findsOneWidget);
  });

  testWidgets('the styles show in Arabic and dark', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.tap(find.byIcon(Icons.translate));
    await tester.tap(find.byIcon(Icons.dark_mode_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Styles'));
    await tester.pumpAndSettle();
    expect(find.byType(CscPhoneField), findsWidgets);
  });
}
