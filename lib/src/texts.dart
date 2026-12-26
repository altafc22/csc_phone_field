import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

/// The words that a `CscPhoneField` shows.
///
/// They follow the language of the app if [languages] has it. To change some
/// of them, use [copyWith]:
///
/// ```dart
/// CscPhoneTexts.of(locale).copyWith(invalid: 'Check the number')
/// ```
@immutable
class CscPhoneTexts {
  /// Creates the texts.
  const CscPhoneTexts({
    this.country = 'Country',
    this.search = 'Search',
    this.noResults = 'No results',
    this.required = 'Enter a phone number',
    this.invalid = 'Enter a valid phone number',
  });

  /// The texts in the language of [locale], or in English.
  factory CscPhoneTexts.of(Locale locale) =>
      _all[locale.languageCode] ?? const CscPhoneTexts();

  /// Title of the list, and label of a separate country field.
  final String country;

  /// Hint in the search box.
  final String search;

  /// Shown when no country matches.
  final String noResults;

  /// Error for an empty field.
  final String required;

  /// Error for a number that cannot exist.
  final String invalid;

  /// The languages that [CscPhoneTexts.of] knows.
  static Iterable<String> get languages => _all.keys;

  /// A copy with some texts changed.
  CscPhoneTexts copyWith({
    String? country,
    String? search,
    String? noResults,
    String? required,
    String? invalid,
  }) => CscPhoneTexts(
    country: country ?? this.country,
    search: search ?? this.search,
    noResults: noResults ?? this.noResults,
    required: required ?? this.required,
    invalid: invalid ?? this.invalid,
  );

  static CscPhoneTexts _t(
    String country,
    String search,
    String noResults,
    String required,
    String invalid,
  ) => CscPhoneTexts(
    country: country,
    search: search,
    noResults: noResults,
    required: required,
    invalid: invalid,
  );

  static final Map<String, CscPhoneTexts> _all = {
    'en': const CscPhoneTexts(),
    'ar': _t(
      'الدولة',
      'بحث',
      'لا توجد نتائج',
      'أدخل رقم الهاتف',
      'أدخل رقم هاتف صحيحًا',
    ),
    'de': _t(
      'Land',
      'Suchen',
      'Keine Ergebnisse',
      'Telefonnummer eingeben',
      'Gültige Telefonnummer eingeben',
    ),
    'es': _t(
      'País',
      'Buscar',
      'Sin resultados',
      'Introduce un número de teléfono',
      'Introduce un número de teléfono válido',
    ),
    'fr': _t(
      'Pays',
      'Rechercher',
      'Aucun résultat',
      'Saisissez un numéro de téléphone',
      'Saisissez un numéro de téléphone valide',
    ),
    'hi': _t(
      'देश',
      'खोजें',
      'कोई परिणाम नहीं',
      'फ़ोन नंबर दर्ज करें',
      'मान्य फ़ोन नंबर दर्ज करें',
    ),
    'id': _t(
      'Negara',
      'Cari',
      'Tidak ada hasil',
      'Masukkan nomor telepon',
      'Masukkan nomor telepon yang valid',
    ),
    'it': _t(
      'Paese',
      'Cerca',
      'Nessun risultato',
      'Inserisci un numero di telefono',
      'Inserisci un numero di telefono valido',
    ),
    'ja': _t('国', '検索', '見つかりません', '電話番号を入力してください', '有効な電話番号を入力してください'),
    'ko': _t('국가', '검색', '결과 없음', '전화번호를 입력하세요', '올바른 전화번호를 입력하세요'),
    'nl': _t(
      'Land',
      'Zoeken',
      'Geen resultaten',
      'Voer een telefoonnummer in',
      'Voer een geldig telefoonnummer in',
    ),
    'pl': _t(
      'Kraj',
      'Szukaj',
      'Brak wyników',
      'Wpisz numer telefonu',
      'Wpisz prawidłowy numer telefonu',
    ),
    'pt': _t(
      'País',
      'Pesquisar',
      'Nenhum resultado',
      'Insira um número de telefone',
      'Insira um número de telefone válido',
    ),
    'ru': _t(
      'Страна',
      'Поиск',
      'Ничего не найдено',
      'Введите номер телефона',
      'Введите правильный номер телефона',
    ),
    'tr': _t(
      'Ülke',
      'Ara',
      'Sonuç yok',
      'Telefon numarası girin',
      'Geçerli bir telefon numarası girin',
    ),
    'uk': _t(
      'Країна',
      'Пошук',
      'Нічого не знайдено',
      'Введіть номер телефону',
      'Введіть правильний номер телефону',
    ),
    'ur': _t(
      'ملک',
      'تلاش کریں',
      'کوئی نتیجہ نہیں',
      'فون نمبر درج کریں',
      'درست فون نمبر درج کریں',
    ),
    'vi': _t(
      'Quốc gia',
      'Tìm kiếm',
      'Không có kết quả',
      'Nhập số điện thoại',
      'Nhập số điện thoại hợp lệ',
    ),
    'zh': _t('国家/地区', '搜索', '无结果', '请输入电话号码', '请输入有效的电话号码'),
  };
}
