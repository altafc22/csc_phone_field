import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'controller.dart';
import 'country.dart';
import 'country_picker.dart';
import 'engine.dart';
import 'flag.dart';
import 'host_scope.dart';
import 'input.dart';
import 'phone_number.dart';
import 'texts.dart';

/// Where the country button is.
enum CscCountryPosition {
  /// Before the number.
  start,

  /// After the number.
  end,

  /// Nowhere. The calling code still shows before the number.
  hidden,
}

/// What a custom country button shows, and how it opens the list.
@immutable
class CscCountryButtonDetails {
  /// Creates the details.
  const CscCountryButtonDetails({
    required this.country,
    required this.name,
    required this.open,
  });

  /// The selected country.
  final CscPhoneCountry country;

  /// Its name in the language of the app.
  final String name;

  /// Opens the list. Null if the user cannot change the country.
  final VoidCallback? open;
}

/// The look of the country button. What is null follows the field.
@immutable
class CscCountryButtonStyle {
  /// Creates the style.
  const CscCountryButtonStyle({
    this.showFlag = true,
    this.showDialCode = true,
    this.showCountryCode = false,
    this.showIcon = true,
    this.flagWidth = 24,
    this.flagBuilder,
    this.icon,
    this.textStyle,
    this.padding,
    this.divider,
    this.spacing = 8,
  });

  /// Whether to show the flag.
  final bool showFlag;

  /// Whether to show the calling code.
  final bool showDialCode;

  /// Whether to show the ISO code of the country.
  final bool showCountryCode;

  /// Whether to show the arrow. It is never there if the user cannot change
  /// the country.
  final bool showIcon;

  /// Width of the flag.
  final double flagWidth;

  /// Draws the flag, for example with [CscFlag.circle].
  final Widget Function(BuildContext context, CscPhoneCountry country)?
  flagBuilder;

  /// Replaces the arrow.
  final Widget? icon;

  /// Style of the codes, instead of the style of the number.
  final TextStyle? textStyle;

  /// Space around the button.
  final EdgeInsetsGeometry? padding;

  /// Goes between the button and the number.
  final Widget? divider;

  /// Space between the flag, the codes and the arrow.
  final double spacing;
}

/// The two parts of the field, for [CscPhoneField.layoutBuilder].
@immutable
class CscPhoneParts {
  /// Creates the parts.
  const CscPhoneParts({required this.country, required this.number});

  /// A field with the country, in the same decoration as [number]. It takes
  /// the width it is given.
  final Widget country;

  /// The field with the number, and with the error message below.
  final Widget number;
}

/// Places the parts of the field.
typedef CscPhoneLayoutBuilder =
    Widget Function(BuildContext context, CscPhoneParts parts);

/// Lets the user pick a country in some other way than from the built-in list.
typedef CscCountryChooser =
    Future<CscPhoneCountry?> Function(
      BuildContext context,
      List<CscPhoneCountry> countries,
      CscPhoneCountry selected,
    );

/// A form field for a phone number of any country, with a country code picker.
///
/// It is a text field, so it looks like the other text fields of the app: it
/// follows the app's [InputDecorationTheme], and takes the same [decoration].
///
/// ```dart
/// CscPhoneField(
///   initialCountry: 'AE',
///   decoration: const InputDecoration(labelText: 'Phone number'),
///   onChanged: (number) => print(number.e164), // +971501234567
/// )
/// ```
///
/// In a [Form], it validates, saves and resets with the other fields.
class CscPhoneField extends FormField<CscPhoneNumber> {
  /// Creates the field.
  CscPhoneField({
    super.key,
    this.controller,
    this.initialCountry,
    this.initialNumber,
    this.countries,
    this.excludedCountries = const [],
    this.favoriteCountries = const [],
    this.lockCountry = false,
    this.detectCountry = true,
    this.decoration = const InputDecoration(),
    this.countryPosition = CscCountryPosition.start,
    this.countryButtonStyle = const CscCountryButtonStyle(),
    this.countryButtonBuilder,
    this.countryDecoration,
    this.layoutBuilder,
    this.pickerStyle = const CscCountryPickerStyle(),
    this.chooseCountry,
    this.texts,
    this.locale,
    this.theme,
    this.isRequired = false,
    this.mobileOnly = false,
    String? Function(CscPhoneNumber number)? validator,
    void Function(CscPhoneNumber number)? onSaved,
    this.onChanged,
    this.onCountryChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTap,
    this.onTapOutside,
    this.formatNumber = true,
    this.limitLength = true,
    this.showExample = true,
    this.focusNode,
    this.autofocus = false,
    this.readOnly = false,
    super.enabled,
    this.style,
    this.textAlign,
    this.keyboardType = TextInputType.phone,
    this.keyboardAppearance,
    this.textInputAction,
    this.autofillHints = const [AutofillHints.telephoneNumber],
    this.inputFormatters = const [],
    this.cursorColor,
    this.cursorWidth = 2,
    this.cursorHeight,
    this.cursorRadius,
    this.showCursor,
    this.scrollPadding = const EdgeInsets.all(20),
    this.contextMenuBuilder,
    super.autovalidateMode,
    super.forceErrorText,
    super.restorationId,
  }) : assert(
         controller == null ||
             (initialCountry == null && initialNumber == null),
         'Give the country and the number to the controller instead.',
       ),
       super(
         onSaved: onSaved == null ? null : (number) => onSaved(number!),
         validator: (number) {
           if (validator != null) return validator(number!);
           // The state replaces these with words in the language of the app.
           if (number!.isEmpty) return isRequired ? _required : null;
           final isRight = mobileOnly ? number.isMobile : number.isValid;
           return isRight ? null : _invalid;
         },
         builder: (field) => (field as _CscPhoneFieldState)._build(),
       );

  static const _required = '\u0000required';
  static const _invalid = '\u0000invalid';

  /// Changes the field from code.
  final CscPhoneController? controller;

  /// The country at first: an ISO code such as `AE`, or a calling code such as
  /// `+971`. Without it, the country of the device.
  ///
  /// It can also come later, for example from a server. The field takes it
  /// over as long as the user has not picked or typed anything.
  final String? initialCountry;

  /// The number at first, such as `+971501234567`.
  final String? initialNumber;

  /// The countries to choose from, by ISO code. All if null. With only one,
  /// there is nothing to choose, and the button is not a button.
  final List<String>? countries;

  /// Countries to leave out, by ISO code.
  final List<String> excludedCountries;

  /// Countries to list first, by ISO code.
  final List<String> favoriteCountries;

  /// Whether to keep the user from changing the country.
  final bool lockCountry;

  /// Whether to select the country of a number that is typed, pasted or filled
  /// in with its calling code.
  final bool detectCountry;

  /// The decoration, as for any [TextField].
  final InputDecoration decoration;

  /// Where the country button is.
  final CscCountryPosition countryPosition;

  /// The look of the country button.
  final CscCountryButtonStyle countryButtonStyle;

  /// Draws the country button.
  final Widget Function(BuildContext context, CscCountryButtonDetails details)?
  countryButtonBuilder;

  /// Decoration of the separate country field that [layoutBuilder] gets. By
  /// default it is like [decoration].
  final InputDecoration? countryDecoration;

  /// Places the country and the number as two fields.
  ///
  /// ```dart
  /// layoutBuilder: (context, parts) => Row(
  ///   crossAxisAlignment: CrossAxisAlignment.start,
  ///   children: [
  ///     SizedBox(width: 130, child: parts.country),
  ///     const SizedBox(width: 12),
  ///     Expanded(child: parts.number),
  ///   ],
  /// )
  /// ```
  final CscPhoneLayoutBuilder? layoutBuilder;

  /// The look of the list of countries.
  final CscCountryPickerStyle pickerStyle;

  /// Opens your own list of countries instead of the built-in one.
  final CscCountryChooser? chooseCountry;

  /// The words to show, instead of those in the language of the app.
  final CscPhoneTexts? texts;

  /// The language of the names and words, instead of the language of the app.
  final Locale? locale;

  /// Overrides the theme of the app.
  final ThemeData? theme;

  /// Whether an empty field is an error. Without effect if there is a
  /// `validator`.
  final bool isRequired;

  /// Whether only numbers that can be mobile phones are valid. Without effect
  /// if there is a `validator`.
  final bool mobileOnly;

  /// Called when the user changes the number or the country.
  final ValueChanged<CscPhoneNumber>? onChanged;

  /// Called when the user changes the country.
  final ValueChanged<CscPhoneCountry>? onCountryChanged;

  /// Called when the user is done, with the button on the keyboard.
  final ValueChanged<CscPhoneNumber>? onSubmitted;

  /// See [TextField.onEditingComplete].
  final VoidCallback? onEditingComplete;

  /// Called when the user taps the number.
  final VoidCallback? onTap;

  /// See [TextField.onTapOutside].
  final TapRegionCallback? onTapOutside;

  /// Whether to group the digits as people in the country do.
  final bool formatNumber;

  /// Whether to stop at the longest number of the country.
  final bool limitLength;

  /// Whether to show a number of the country as a hint, if [decoration] has no
  /// hint.
  final bool showExample;

  /// The focus of the number.
  final FocusNode? focusNode;

  /// See [TextField.autofocus].
  final bool autofocus;

  /// Whether the user can only read the number and the country.
  final bool readOnly;

  /// Style of the number and the calling code.
  final TextStyle? style;

  /// Alignment of the number. By default it is next to the calling code.
  final TextAlign? textAlign;

  /// See [TextField.keyboardType].
  final TextInputType keyboardType;

  /// See [TextField.keyboardAppearance].
  final Brightness? keyboardAppearance;

  /// See [TextField.textInputAction].
  final TextInputAction? textInputAction;

  /// See [TextField.autofillHints].
  final Iterable<String>? autofillHints;

  /// Your own formatters. They run before the digits are grouped.
  final List<TextInputFormatter> inputFormatters;

  /// See [TextField.cursorColor].
  final Color? cursorColor;

  /// See [TextField.cursorWidth].
  final double cursorWidth;

  /// See [TextField.cursorHeight].
  final double? cursorHeight;

  /// See [TextField.cursorRadius].
  final Radius? cursorRadius;

  /// See [TextField.showCursor].
  final bool? showCursor;

  /// See [TextField.scrollPadding].
  final EdgeInsets scrollPadding;

  /// See [TextField.contextMenuBuilder].
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  @override
  FormFieldState<CscPhoneNumber> createState() => _CscPhoneFieldState();
}

class _CscPhoneFieldState extends FormFieldState<CscPhoneNumber> {
  final _text = TextEditingController();
  CscPhoneController? _ownController;
  FocusNode? _ownFocus;
  late CscPhoneNumber _first;
  bool _isTouched = false;

  /// What the user is typing is not a number of any country yet.
  bool _isRaw = false;

  @override
  CscPhoneField get widget => super.widget as CscPhoneField;

  CscPhoneController get _controller => widget.controller ?? _ownController!;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  CscPhoneCountry get _country => _controller.country;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _ownController = CscPhoneController(number: _initial());
    }
    _first = _controller.value;
    _controller.addListener(_onController);
    setValue(_first);
    _showDigits();
  }

  @override
  void didUpdateWidget(CscPhoneField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_onController);
      if (widget.controller == null) {
        _ownController = CscPhoneController(number: value);
      } else {
        _ownController?.dispose();
        _ownController = null;
      }
      _controller.addListener(_onController);
      setValue(_controller.value);
      _showDigits();
    } else if (widget.controller == null &&
        !_isTouched &&
        (oldWidget.initialCountry != widget.initialCountry ||
            oldWidget.initialNumber != widget.initialNumber)) {
      _first = _initial();
      // Without telling the form, which may be building.
      _controller.removeListener(_onController);
      _controller.value = _first;
      _controller.addListener(_onController);
      setValue(_first);
      _showDigits();
    } else if (oldWidget.formatNumber != widget.formatNumber) {
      _showDigits();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onController);
    _ownController?.dispose();
    _ownFocus?.dispose();
    _text.dispose();
    super.dispose();
  }

  CscPhoneNumber _initial() {
    final given = widget.initialCountry;
    final country = given == null ? null : CscPhoneCountry.tryParse(given);
    assert(
      given == null || country != null,
      'initialCountry is "$given", which is no ISO code or calling code.',
    );
    if (widget.initialNumber case final text?) {
      final number = CscPhoneNumber.tryParse(
        text,
        country: country ?? _deviceCountry(),
      );
      if (number != null) return number;
    }
    return CscPhoneNumber(country ?? _deviceCountry(), '');
  }

  CscPhoneCountry _deviceCountry() {
    final allowed = _countries;
    final code = WidgetsBinding.instance.platformDispatcher.locale.countryCode;
    final device = code == null ? null : CscPhoneCountry.tryParse(code);
    if (device != null && allowed.contains(device)) return device;
    for (final code in [...widget.favoriteCountries, 'US']) {
      final country = CscPhoneCountry.tryParse(code);
      if (country != null && allowed.contains(country)) return country;
    }
    return allowed.first;
  }

  List<CscPhoneCountry> get _countries {
    final only = widget.countries;
    if (only == null && widget.excludedCountries.isEmpty) {
      return CscPhoneCountry.values;
    }
    final excluded = widget.excludedCountries.map(CscPhoneCountry.parse);
    final list = [
      for (final country
          in only?.map(CscPhoneCountry.parse) ?? CscPhoneCountry.values)
        if (!excluded.contains(country)) country,
    ];
    assert(list.isNotEmpty, 'There must be a country to choose.');
    return list;
  }

  bool get _canChooseCountry =>
      widget.enabled &&
      !widget.readOnly &&
      !widget.lockCountry &&
      _countries.length > 1;

  void _showDigits() {
    _isRaw = false;
    final text = PhoneInputFormatter.textFor(
      _country,
      _controller.value.nationalNumber,
      format: widget.formatNumber,
    );
    if (_text.text == text) return;
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// The number changed from code.
  void _onController() {
    if (_controller.value == value) return;
    didChange(_controller.value);
    _showDigits();
  }

  /// The user changed the number.
  void _change(CscPhoneNumber number) {
    final before = value!;
    _isTouched = true;
    didChange(number);
    _controller.value = number;
    if (before == number) return;
    if (before.country != number.country) {
      widget.onCountryChanged?.call(number.country);
    }
    widget.onChanged?.call(number);
  }

  /// A country that came with a number, waiting for the rest of the change.
  CscPhoneCountry? _incoming;

  bool _onIncomingCountry(CscPhoneCountry country) {
    if (!widget.detectCountry ||
        widget.lockCountry ||
        !_countries.contains(country)) {
      return false;
    }
    _incoming = country;
    // The text may stay the same, and then there is no other call.
    scheduleMicrotask(() {
      if (mounted && _incoming != null) _onText(_text.text);
    });
    return true;
  }

  void _onText(String text) {
    final typed = TypedDigits.read(text);
    final country = _incoming ?? _country;
    _incoming = null;
    _isRaw = typed.isInternational;
    _change(
      CscPhoneNumber(
        country,
        _isRaw ? typed.digits : withoutPrefix(country.rules, typed.digits),
      ),
    );
  }

  Future<void> _open() async {
    final countries = _countries;
    final choose = widget.chooseCountry;
    final country = choose != null
        ? await choose(_inner, countries, _country)
        : await showCscCountryPicker(
            _inner,
            countries: countries,
            favorites: [
              for (final code in widget.favoriteCountries)
                CscPhoneCountry.parse(code),
            ],
            selected: _country,
            style: widget.pickerStyle,
            texts: _texts,
            locale: _locale,
            theme: widget.theme,
          );
    if (!mounted || country == null) return;
    final digits = _isRaw ? '' : value!.nationalNumber;
    _change(CscPhoneNumber(country, digits));
    _showDigits();
    _focus.requestFocus();
  }

  @override
  void reset() {
    _controller.removeListener(_onController);
    _controller.value = _first;
    _controller.addListener(_onController);
    super.reset();
    setValue(_first);
    _isTouched = false;
    _showDigits();
    widget.onChanged?.call(_first);
  }

  @override
  String? get errorText => switch (super.errorText) {
    CscPhoneField._required => _texts.required,
    CscPhoneField._invalid => _texts.invalid,
    final text => text,
  };

  Locale get _locale =>
      widget.locale ??
      Localizations.maybeLocaleOf(context) ??
      const Locale('en');

  CscPhoneTexts get _texts => widget.texts ?? CscPhoneTexts.of(_locale);

  /// Below what the field needs from the app.
  late BuildContext _inner;

  Widget _build() {
    final needsScope =
        widget.theme != null ||
        context.findAncestorWidgetOfExactType<Theme>() == null ||
        !CscHostScope.hasLocalizations(context) ||
        context.findAncestorWidgetOfExactType<Material>() == null;
    final field = Builder(builder: (context) => _buildField(_inner = context));
    return needsScope ? CscHostScope(theme: widget.theme, child: field) : field;
  }

  Widget _buildField(BuildContext context) {
    final layout = widget.layoutBuilder;
    final parts = CscPhoneParts(
      country: layout == null ? const SizedBox() : _buildCountryField(context),
      number: _buildNumberField(context, isSeparate: layout != null),
    );
    return layout == null ? parts.number : layout(context, parts);
  }

  TextStyle _textStyle(ThemeData theme) {
    final base = theme.textTheme.bodyLarge ?? const TextStyle(fontSize: 16);
    final style = base.merge(widget.style);
    return widget.enabled
        ? style
        : style.copyWith(color: style.color?.withValues(alpha: 0.38));
  }

  Widget _buildNumberField(BuildContext context, {required bool isSeparate}) {
    final theme = Theme.of(context);
    final given = widget.decoration;
    final style = _textStyle(theme);
    final button = widget.countryButtonStyle;
    final hasButton =
        !isSeparate && widget.countryPosition != CscCountryPosition.hidden;
    final isAtEnd = widget.countryPosition == CscCountryPosition.end;
    final showsCode = !isSeparate && button.showDialCode;

    // A label that floats inside the border pushes the number down, away from
    // the middle where icons are. Then the calling code goes on the line of
    // the number, as a prefix.
    final themed = given.applyDefaults(theme.inputDecorationTheme);
    final border =
        themed.border ?? themed.enabledBorder ?? themed.focusedBorder;
    final hasLabel = given.label != null || given.labelText != null;
    final pushesDown =
        hasLabel &&
        !(border?.isOutline ?? false) &&
        themed.floatingLabelBehavior != FloatingLabelBehavior.never;
    final codeIsPrefix =
        showsCode &&
        widget.countryButtonBuilder == null &&
        (pushesDown || !hasButton || isAtEnd);

    final code = codeIsPrefix
        ? Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              '+${_country.dialCode}',
              textDirection: TextDirection.ltr,
              style: button.textStyle ?? style,
            ),
          )
        : null;
    final flag = hasButton
        ? _buildButton(
            context,
            style,
            showsCode: showsCode && !codeIsPrefix,
            inset: _inset(themed, border, theme),
          )
        : null;

    // Phone numbers read from left to right in every language, so the calling
    // code is on the left of them in Arabic too.
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final buttonIsFirst = isAtEnd == isRtl;
    var decoration = given.copyWith(
      enabled: widget.enabled && given.enabled,
      errorText: errorText,
      hintText:
          given.hintText ??
          (widget.showExample && given.hint == null
              ? _country.exampleNumber
              : null),
      // Read with the digits, not with the language around them.
      hintTextDirection: given.hintTextDirection ?? TextDirection.ltr,
    );
    if (code != null) {
      // Without a label, the code must show in an empty field too.
      decoration = isRtl
          ? decoration.copyWith(suffix: _besides(code, given.suffix, false))
          : decoration.copyWith(prefix: _besides(given.prefix, code, true));
      if (!hasLabel) {
        decoration = decoration.copyWith(
          floatingLabelBehavior: FloatingLabelBehavior.always,
        );
      }
    }
    if (flag != null) {
      const constraints = BoxConstraints(minHeight: 40);
      decoration = buttonIsFirst
          ? decoration.copyWith(
              prefixIcon: _besides(given.prefixIcon, flag, true),
              prefixIconConstraints:
                  themed.prefixIconConstraints ?? constraints,
            )
          : decoration.copyWith(
              suffixIcon: _besides(flag, given.suffixIcon, false),
              suffixIconConstraints:
                  themed.suffixIconConstraints ?? constraints,
            );
    }

    void onSubmitted(String _) => widget.onSubmitted?.call(value!);
    return TextField(
      controller: _text,
      focusNode: _focus,
      decoration: decoration,
      style: widget.style,
      textDirection: TextDirection.ltr,
      textAlign: widget.textAlign ?? TextAlign.left,
      keyboardType: widget.keyboardType,
      keyboardAppearance: widget.keyboardAppearance,
      textInputAction: widget.textInputAction,
      autofillHints: widget.enabled ? widget.autofillHints : null,
      autofocus: widget.autofocus,
      readOnly: widget.readOnly,
      showCursor: widget.showCursor ?? (widget.readOnly ? false : null),
      enabled: widget.enabled,
      autocorrect: false,
      enableSuggestions: false,
      onTap: widget.onTap,
      onTapOutside: widget.onTapOutside,
      onChanged: _onText,
      onSubmitted: onSubmitted,
      onEditingComplete: widget.onEditingComplete,
      cursorColor: widget.cursorColor,
      cursorWidth: widget.cursorWidth,
      cursorHeight: widget.cursorHeight,
      cursorRadius: widget.cursorRadius,
      scrollPadding: widget.scrollPadding,
      contextMenuBuilder: widget.contextMenuBuilder ?? _contextMenu,
      inputFormatters: [
        ...widget.inputFormatters,
        PhoneInputFormatter(
          country: () => _incoming ?? _country,
          onCountry: _onIncomingCountry,
          format: widget.formatNumber,
          limitLength: widget.limitLength,
        ),
      ],
    );
  }

  static Widget _contextMenu(BuildContext context, EditableTextState state) =>
      AdaptiveTextSelectionToolbar.editableText(editableTextState: state);

  /// Puts two widgets next to each other, if both are there.
  static Widget? _besides(Widget? first, Widget? second, bool firstIsTheirs) {
    if (first == null || second == null) return first ?? second;
    const gap = EdgeInsets.symmetric(horizontal: 12);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        firstIsTheirs
            ? Padding(padding: gap.copyWith(right: 0), child: first)
            : first,
        firstIsTheirs
            ? second
            : Padding(padding: gap.copyWith(left: 0), child: second),
      ],
    );
  }

  Widget _buildButton(
    BuildContext context,
    TextStyle style, {
    required bool showsCode,
    required double inset,
  }) {
    final button = widget.countryButtonStyle;
    final open = _canChooseCountry ? _open : null;
    final isAtEnd = widget.countryPosition == CscCountryPosition.end;
    final name = _country.nameIn(_locale);
    final Widget content;
    if (widget.countryButtonBuilder case final builder?) {
      content = builder(
        context,
        CscCountryButtonDetails(country: _country, name: name, open: open),
      );
    } else {
      content = Padding(
        padding:
            button.padding ??
            (isAtEnd
                ? EdgeInsets.only(left: 8, right: math.max(inset, 4))
                : EdgeInsets.only(left: inset, right: 4)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: button.spacing,
          children: _buttonContent(context, style, showsCode: showsCode),
        ),
      );
    }

    final target = Semantics(
      container: true,
      button: open != null,
      enabled: widget.enabled,
      label: _texts.country,
      value: '$name, +${_country.dialCode}',
      onTap: open,
      excludeSemantics: true,
      child: InkWell(
        onTap: open,
        // On a phone, "next" on the keyboard goes to the number.
        canRequestFocus: open != null && _hasKeyboard(context),
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Center(widthFactor: 1, heightFactor: 1, child: content),
        ),
      ),
    );
    final divider = button.divider;
    return Directionality(
      // The same order in every language, as for the number.
      textDirection: TextDirection.ltr,
      child: divider == null
          ? target
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: isAtEnd ? [divider, target] : [target, divider],
            ),
    );
  }

  /// Where the text of a field without a button starts, so that the flag is
  /// right below it.
  static double _inset(
    InputDecoration decoration,
    InputBorder? border,
    ThemeData theme,
  ) {
    final isOutline = border?.isOutline ?? false;
    final isFilled = decoration.filled ?? false;
    final given = decoration.contentPadding?.resolve(TextDirection.ltr).left;
    final gap = !theme.useMaterial3
        ? 0.0
        : border is OutlineInputBorder
        ? border.gapPadding
        : isOutline || isFilled
        ? 4.0
        : 0.0;
    return (given ?? (isOutline || isFilled ? 12 : 0)) + gap;
  }

  static bool _hasKeyboard(BuildContext context) =>
      switch (Theme.of(context).platform) {
        TargetPlatform.android || TargetPlatform.iOS => false,
        _ => true,
      };

  List<Widget> _buttonContent(
    BuildContext context,
    TextStyle style, {
    required bool showsCode,
  }) {
    final button = widget.countryButtonStyle;
    final colors = Theme.of(context).colorScheme;
    final textStyle = button.textStyle ?? style;
    return [
      if (button.showFlag)
        Opacity(
          opacity: widget.enabled ? 1 : 0.5,
          child:
              button.flagBuilder?.call(context, _country) ??
              CscFlag(_country, width: button.flagWidth),
        ),
      if (button.showCountryCode) Text(_country.iso2, style: textStyle),
      if (showsCode)
        Text(
          '+${_country.dialCode}',
          textDirection: TextDirection.ltr,
          style: textStyle,
        ),
      if (button.showIcon && _canChooseCountry)
        IconTheme.merge(
          data: IconThemeData(size: 20, color: colors.onSurfaceVariant),
          child: button.icon ?? const Icon(Icons.keyboard_arrow_down_rounded),
        ),
    ];
  }

  /// The country as a field of its own, next to the number.
  Widget _buildCountryField(BuildContext context) {
    final theme = Theme.of(context);
    final style = _textStyle(theme);
    final given = widget.decoration;
    final themed = given.applyDefaults(theme.inputDecorationTheme);
    final hasLabel = given.label != null || given.labelText != null;
    final open = _canChooseCountry ? _open : null;
    final decoration =
        widget.countryDecoration ??
        InputDecoration(
          labelText: hasLabel ? _texts.country : null,
          labelStyle: given.labelStyle,
          floatingLabelStyle: given.floatingLabelStyle,
          floatingLabelBehavior: given.floatingLabelBehavior,
          floatingLabelAlignment: given.floatingLabelAlignment,
          isDense: given.isDense,
          isCollapsed: given.isCollapsed,
          contentPadding: given.contentPadding,
          filled: given.filled,
          fillColor: given.fillColor,
          hoverColor: given.hoverColor,
          border: given.border,
          enabledBorder: given.enabledBorder,
          focusedBorder: given.focusedBorder,
          disabledBorder: given.disabledBorder,
          constraints: given.constraints,
          visualDensity: given.visualDensity,
        );
    final button = widget.countryButtonStyle;
    final content = widget.countryButtonBuilder != null
        ? widget.countryButtonBuilder!(
            context,
            CscCountryButtonDetails(
              country: _country,
              name: _country.nameIn(_locale),
              open: open,
            ),
          )
        : LayoutBuilder(
            builder: (context, constraints) {
              final items = _buttonContent(
                context,
                style,
                showsCode: button.showDialCode,
              );
              final arrow = button.showIcon && open != null
                  ? items.removeLast()
                  : null;
              // Not higher than a line of text, or the field would grow.
              final line = _lineHeight(context, style);
              return SizedBox(
                height: line,
                child: OverflowBox(
                  maxHeight: math.max(line, 32),
                  child: Row(
                    spacing: button.spacing,
                    children: [
                      Expanded(
                        child: Row(
                          spacing: button.spacing,
                          children: [
                            for (final item in items)
                              item is Text ? Flexible(child: item) : item,
                          ],
                        ),
                      ),
                      ?arrow,
                    ],
                  ),
                ),
              );
            },
          );
    final border =
        themed.border ?? themed.enabledBorder ?? themed.focusedBorder;
    return Semantics(
      container: true,
      button: open != null,
      enabled: widget.enabled,
      label: _texts.country,
      value: '${_country.nameIn(_locale)}, +${_country.dialCode}',
      onTap: open,
      excludeSemantics: true,
      child: InkWell(
        onTap: open,
        canRequestFocus: open != null && _hasKeyboard(context),
        borderRadius: border is OutlineInputBorder
            ? border.borderRadius
            : const BorderRadius.vertical(top: Radius.circular(4)),
        child: InputDecorator(
          decoration: decoration.copyWith(
            enabled: widget.enabled && decoration.enabled,
          ),
          baseStyle: style,
          child: content,
        ),
      ),
    );
  }

  static double _lineHeight(BuildContext context, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }
}
