import 'package:csc_phone_field/csc_phone_field.dart';
import 'package:material_ui/material_ui.dart';

import 'styles.dart';

void main() => runApp(const ExampleApp());

/// The example app.
class ExampleApp extends StatefulWidget {
  /// Creates the app.
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  bool _isDark = false;
  bool _isArabic = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'csc_phone_field',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: Colors.indigo),
    darkTheme: ThemeData(
      colorSchemeSeed: Colors.indigo,
      brightness: Brightness.dark,
    ),
    themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
    locale: _isArabic ? const Locale('ar') : const Locale('en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Phone field'),
          actions: [
            IconButton(
              tooltip: 'Arabic',
              icon: const Icon(Icons.translate),
              onPressed: () => setState(() => _isArabic = !_isArabic),
            ),
            IconButton(
              tooltip: 'Dark',
              icon: const Icon(Icons.dark_mode_outlined),
              onPressed: () => setState(() => _isDark = !_isDark),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Form'),
              Tab(text: 'Styles'),
            ],
          ),
        ),
        body: const TabBarView(children: [SignUpForm(), StylesPage()]),
      ),
    ),
  );
}

/// A form with a phone number among other fields.
class SignUpForm extends StatefulWidget {
  /// Creates the form.
  const SignUpForm({super.key});

  @override
  State<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<SignUpForm> {
  final _form = GlobalKey<FormState>();
  CscPhoneNumber? _saved;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder();
    final saved = _saved;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    String say(String english, String arabic) => isArabic ? arabic : english;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            decoration: InputDecoration(
              labelText: say('Full name', 'الاسم الكامل'),
              border: border,
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),
          CscPhoneField(
            initialCountry: 'AE',
            favoriteCountries: const ['AE', 'SA', 'IN'],
            isRequired: true,
            decoration: InputDecoration(
              labelText: say('Phone number', 'رقم الهاتف'),
              border: border,
            ),
            textInputAction: TextInputAction.next,
            onSaved: (number) => _saved = number,
          ),
          const SizedBox(height: 16),
          TextFormField(
            decoration: InputDecoration(
              labelText: say('Email', 'البريد الإلكتروني'),
              border: border,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _submit,
            child: Text(say('Sign up', 'إنشاء حساب')),
          ),
          if (saved != null && saved.isNotEmpty) ...[
            const SizedBox(height: 24),
            SelectableText(
              'To store: ${saved.e164}\n'
              'To show: ${saved.international}\n'
              'At home: ${saved.national}\n'
              'Country: ${saved.country.name}\n'
              'Type: ${saved.type.name}',
            ),
          ],
        ],
      ),
    );
  }
}
