import 'package:material_ui/material_ui.dart';

import 'country.dart';
import 'flag.dart';
import 'fold.dart';
import 'host_scope.dart';
import 'texts.dart';

/// How the list of countries opens.
enum CscCountryPickerMode {
  /// A bottom sheet on a narrow window, a dialog on a wide one.
  adaptive,

  /// A dialog.
  dialog,

  /// A bottom sheet.
  bottomSheet,
}

/// Draws a country in the list. Taps are handled for it.
typedef CscCountryItemBuilder =
    Widget Function(
      BuildContext context,
      CscPhoneCountry country, {
      required bool isSelected,
    });

/// The look of the list of countries. What is null follows the app's theme.
@immutable
class CscCountryPickerStyle {
  /// Creates the style.
  const CscCountryPickerStyle({
    this.mode = CscCountryPickerMode.adaptive,
    this.title,
    this.showTitle = true,
    this.titleStyle,
    this.showSearch,
    this.autofocusSearch = false,
    this.searchDecoration,
    this.searchStyle,
    this.nameStyle,
    this.dialCodeStyle,
    this.showDialCode = true,
    this.flagBuilder,
    this.itemBuilder,
    this.itemExtent,
    this.backgroundColor,
    this.shape,
    this.elevation,
    this.width = 400,
    this.height = 560,
    this.heightFactor = 0.85,
  });

  /// Dialog or bottom sheet.
  final CscCountryPickerMode mode;

  /// Title, instead of the word for "Country".
  final String? title;

  /// Whether to show the title and the close button.
  final bool showTitle;

  /// Style of the title.
  final TextStyle? titleStyle;

  /// Whether to show the search box. If null, it shows for more than eight
  /// countries.
  final bool? showSearch;

  /// Whether the search box takes the focus, and opens the keyboard, at once.
  final bool autofocusSearch;

  /// Decoration of the search box.
  final InputDecoration? searchDecoration;

  /// Style of the text in the search box.
  final TextStyle? searchStyle;

  /// Style of the country names.
  final TextStyle? nameStyle;

  /// Style of the calling codes.
  final TextStyle? dialCodeStyle;

  /// Whether to show the calling codes.
  final bool showDialCode;

  /// Draws the flags.
  final Widget Function(BuildContext context, CscPhoneCountry country)?
  flagBuilder;

  /// Draws the whole row of a country.
  final CscCountryItemBuilder? itemBuilder;

  /// Fixed height of the rows.
  final double? itemExtent;

  /// Background.
  final Color? backgroundColor;

  /// Shape of the dialog or sheet.
  final ShapeBorder? shape;

  /// Shadow of the dialog or sheet.
  final double? elevation;

  /// Largest width of the dialog.
  final double width;

  /// Largest height of the dialog.
  final double height;

  /// Height of the bottom sheet, as a part of the window.
  final double heightFactor;
}

/// Lets the user pick one of [countries], or of all countries.
///
/// `CscPhoneField` uses this. Call it for a button of your own.
Future<CscPhoneCountry?> showCscCountryPicker(
  BuildContext context, {
  List<CscPhoneCountry>? countries,
  List<CscPhoneCountry> favorites = const [],
  CscPhoneCountry? selected,
  CscCountryPickerStyle style = const CscCountryPickerStyle(),
  CscPhoneTexts? texts,
  Locale? locale,
  ThemeData? theme,
}) {
  // Read here, because the route is not below the widget that opens it.
  final data = CscHostScope.themeOf(context, theme);
  final language =
      locale ?? Localizations.maybeLocaleOf(context) ?? const Locale('en');
  final direction = Directionality.of(context);
  Widget list(BuildContext context) => CscHostScope(
    theme: data,
    child: Directionality(
      textDirection: direction,
      child: _CountryList(
        countries: countries ?? CscPhoneCountry.values,
        favorites: favorites,
        selected: selected,
        style: style,
        texts: texts ?? CscPhoneTexts.of(language),
        locale: language,
      ),
    ),
  );

  final isSheet = switch (style.mode) {
    CscCountryPickerMode.dialog => false,
    CscCountryPickerMode.bottomSheet => true,
    CscCountryPickerMode.adaptive => MediaQuery.sizeOf(context).width < 600,
  };
  final hasLocalizations = CscHostScope.hasLocalizations(
    Navigator.of(context).context,
  );
  if (!isSheet) {
    Widget dialog(BuildContext context) => CscHostScope(
      theme: data,
      child: Dialog(
        clipBehavior: Clip.antiAlias,
        backgroundColor: style.backgroundColor,
        elevation: style.elevation,
        shape: style.shape,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: style.width,
            maxHeight: style.height,
          ),
          child: list(context),
        ),
      ),
    );
    if (hasLocalizations) {
      return showDialog<CscPhoneCountry>(context: context, builder: dialog);
    }
    return showGeneralDialog<CscPhoneCountry>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      pageBuilder: (context, _, _) => dialog(context),
    );
  }

  final sheetTheme = data.bottomSheetTheme;
  final color =
      style.backgroundColor ??
      sheetTheme.modalBackgroundColor ??
      sheetTheme.backgroundColor ??
      data.colorScheme.surfaceContainerLow;
  final shape =
      style.shape ??
      sheetTheme.shape ??
      const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      );
  final constraints =
      sheetTheme.constraints ?? const BoxConstraints(maxWidth: 640);
  Widget sheet(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      top: 8,
      bottom: MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: FractionallySizedBox(
      heightFactor: style.heightFactor,
      child: list(context),
    ),
  );

  if (hasLocalizations) {
    return showModalBottomSheet<CscPhoneCountry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      clipBehavior: Clip.antiAlias,
      backgroundColor: color,
      elevation: style.elevation,
      constraints: constraints,
      shape: shape,
      builder: sheet,
    );
  }
  // The route of a modal bottom sheet needs localizations that an app on
  // package:flutter/material.dart does not have, so slide in a dialog.
  return showGeneralDialog<CscPhoneCountry>(
    context: context,
    useRootNavigator: false,
    barrierDismissible: true,
    barrierLabel: 'Close',
    transitionDuration: const Duration(milliseconds: 250),
    transitionBuilder: (context, animation, _, child) => SlideTransition(
      position: Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
    pageBuilder: (context, _, _) => SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: constraints,
          child: Material(
            color: color,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: sheet(context),
          ),
        ),
      ),
    ),
  );
}

class _CountryList extends StatefulWidget {
  const _CountryList({
    required this.countries,
    required this.favorites,
    required this.selected,
    required this.style,
    required this.texts,
    required this.locale,
  });

  final List<CscPhoneCountry> countries;
  final List<CscPhoneCountry> favorites;
  final CscPhoneCountry? selected;
  final CscCountryPickerStyle style;
  final CscPhoneTexts texts;
  final Locale locale;

  @override
  State<_CountryList> createState() => _CountryListState();
}

class _CountryListState extends State<_CountryList> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  late final List<CscPhoneCountry> _all;
  late final Map<CscPhoneCountry, List<String>> _names;
  late List<CscPhoneCountry> _shown;
  late final int _pinned;

  @override
  void initState() {
    super.initState();
    final sorted = widget.countries.toSet().toList();
    _names = {
      for (final country in sorted)
        country: [
          foldText(country.nameIn(widget.locale)),
          foldText(country.name),
        ],
    };
    sorted.sort((a, b) => _names[a]!.first.compareTo(_names[b]!.first));
    final favorites = widget.favorites
        .where(_names.containsKey)
        .toSet()
        .toList();
    _pinned = favorites.length;
    _all = [...favorites, ...sorted];
    _shown = _all;
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _find(String query) {
    final text = foldText(query);
    final code = query.trim().toUpperCase();
    final digits = code.replaceFirst(RegExp(r'^(\+|00)'), '');
    final isCode = digits.isNotEmpty && int.tryParse(digits) != null;
    int? rank(CscPhoneCountry country) {
      if (isCode) {
        if (country.dialCode == digits) return country.rules.isMain ? 0 : 1;
        return country.dialCode.startsWith(digits) ? 2 : null;
      }
      if (country.iso2 == code) return 0;
      final names = _names[country]!;
      if (names.any((name) => name.startsWith(text))) return 1;
      if (names.any((name) => name.contains(' $text'))) return 2;
      return names.any((name) => name.contains(text)) ? 3 : null;
    }

    setState(() {
      if (text.isEmpty) {
        _shown = _all;
      } else {
        final groups = List.generate(4, (_) => <CscPhoneCountry>[]);
        for (final country in _all.skip(_pinned)) {
          if (rank(country) case final value?) groups[value].add(country);
        }
        _shown = [for (final group in groups) ...group];
      }
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final theme = Theme.of(context);
    final searches = style.showSearch ?? widget.countries.length > 8;
    return LayoutBuilder(
      builder: (context, constraints) {
        // On a phone in landscape, the keyboard leaves room for little.
        final isLow = constraints.maxHeight < 220;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (style.showTitle && !isLow)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          style.title ?? widget.texts.country,
                          style:
                              style.titleStyle ?? theme.textTheme.titleMedium,
                        ),
                      ),
                    ),
                    const CloseButton(),
                  ],
                ),
              ),
            if (searches)
              Flexible(
                key: const ValueKey('search'),
                flex: 0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    controller: _search,
                    autofocus: style.autofocusSearch,
                    autocorrect: false,
                    textInputAction: TextInputAction.search,
                    style: style.searchStyle,
                    decoration:
                        style.searchDecoration ??
                        InputDecoration(
                          isDense: true,
                          hintText: widget.texts.search,
                          prefixIcon: const Icon(Icons.search),
                          border:
                              theme.inputDecorationTheme.border ??
                              const OutlineInputBorder(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(8),
                                ),
                              ),
                        ),
                    onChanged: _find,
                    onSubmitted: (_) {
                      if (_search.text.trim().isNotEmpty && _shown.isNotEmpty) {
                        Navigator.pop(context, _shown.first);
                      }
                    },
                  ),
                ),
              ),
            Expanded(
              child: _shown.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(widget.texts.noResults),
                        ),
                      ),
                    )
                  // Highlights and ripples are drawn on the nearest Material,
                  // so it must end where the list does.
                  : Material(
                      type: MaterialType.transparency,
                      clipBehavior: Clip.hardEdge,
                      child: Scrollbar(
                        controller: _scroll,
                        child: ListView.builder(
                          controller: _scroll,
                          padding: EdgeInsets.only(
                            bottom: 8 + MediaQuery.paddingOf(context).bottom,
                          ),
                          itemCount: _shown.length,
                          itemBuilder: (context, index) {
                            final item = _item(theme, _shown[index]);
                            final isBelowFavorites =
                                identical(_shown, _all) &&
                                _pinned > 0 &&
                                index == _pinned;
                            return isBelowFavorites
                                ? Column(
                                    children: [const Divider(height: 9), item],
                                  )
                                : item;
                          },
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _item(ThemeData theme, CscPhoneCountry country) {
    final style = widget.style;
    final isSelected = country == widget.selected;
    void pick() => Navigator.pop(context, country);
    if (style.itemBuilder case final builder?) {
      return SizedBox(
        height: style.itemExtent,
        child: Semantics(
          button: true,
          selected: isSelected,
          child: InkWell(
            onTap: pick,
            child: builder(context, country, isSelected: isSelected),
          ),
        ),
      );
    }
    final name = Text(
      country.nameIn(widget.locale),
      style: style.nameStyle ?? theme.textTheme.bodyLarge,
    );
    return SizedBox(
      height: style.itemExtent,
      child: ListTile(
        dense: true,
        selected: isSelected,
        selectedTileColor: theme.colorScheme.primary.withValues(alpha: 0.08),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        leading:
            style.flagBuilder?.call(context, country) ??
            CscFlag(country, width: 28),
        title: name,
        trailing: style.showDialCode
            ? Text(
                '+${country.dialCode}',
                textDirection: TextDirection.ltr,
                style:
                    style.dialCodeStyle ??
                    theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
              )
            : null,
        onTap: pick,
      ),
    );
  }
}
