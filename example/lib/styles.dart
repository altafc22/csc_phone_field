import 'package:csc_phone_field/csc_phone_field.dart';
import 'package:material_ui/material_ui.dart';

/// The field in several designs, each below a text field with the same
/// decoration.
class StylesPage extends StatelessWidget {
  /// Creates the page.
  const StylesPage({super.key, this.number = '501234567'});

  /// The number in the fields.
  final String? number;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final round = OutlineInputBorder(
      borderRadius: BorderRadius.circular(30),
      borderSide: BorderSide.none,
    );
    Widget pair(String title, InputDecoration look, Widget field) => Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          TextFormField(
            initialValue: number == null ? '' : 'Altaf',
            decoration: look.copyWith(
              labelText: look.labelText == null ? null : 'Name',
              hintText: 'Name',
            ),
          ),
          field,
        ],
      ),
    );

    const outline = InputDecoration(
      labelText: 'Phone',
      border: OutlineInputBorder(),
    );
    const filled = InputDecoration(labelText: 'Phone', filled: true);
    const line = InputDecoration(labelText: 'Phone');
    final pill = InputDecoration(filled: true, border: round);
    final soft = InputDecoration(
      labelText: 'Phone',
      isDense: true,
      filled: true,
      fillColor: colors.primaryContainer.withValues(alpha: 0.35),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: colors.primary),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        pair(
          'Outline',
          outline,
          CscPhoneField(
            initialCountry: 'AE',
            initialNumber: number,
            decoration: outline,
          ),
        ),
        pair(
          'Filled',
          filled,
          CscPhoneField(
            initialCountry: 'IN',
            initialNumber: number == null ? null : '9812345678',
            decoration: filled,
          ),
        ),
        pair(
          'Line',
          line,
          CscPhoneField(
            initialCountry: 'GB',
            initialNumber: number == null ? null : '7400123456',
            decoration: line,
          ),
        ),
        pair(
          'Round, with a round flag',
          pill,
          CscPhoneField(
            initialCountry: 'US',
            initialNumber: number == null ? null : '2015550123',
            decoration: pill,
            countryButtonStyle: CscCountryButtonStyle(
              padding: const EdgeInsets.only(left: 16, right: 8),
              flagBuilder: (context, country) => CscFlag.circle(country),
            ),
          ),
        ),
        pair(
          'Small, with a divider',
          soft,
          CscPhoneField(
            initialCountry: 'SA',
            initialNumber: number == null ? null : '512345678',
            decoration: soft,
            countryButtonStyle: const CscCountryButtonStyle(
              divider: SizedBox(height: 20, child: VerticalDivider(width: 17)),
            ),
          ),
        ),
        pair(
          'Two fields',
          outline,
          CscPhoneField(
            initialCountry: 'EG',
            initialNumber: number == null ? null : '1001234567',
            decoration: outline,
            layoutBuilder: (context, parts) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 136, child: parts.country),
                const SizedBox(width: 12),
                Expanded(child: parts.number),
              ],
            ),
          ),
        ),
        pair(
          'Country at the end',
          outline,
          CscPhoneField(
            initialCountry: 'JP',
            initialNumber: number == null ? null : '9012345678',
            decoration: outline,
            countryPosition: CscCountryPosition.end,
          ),
        ),
      ],
    );
  }
}
