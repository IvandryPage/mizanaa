class Language {
  final int id;
  final String flag;
  final String name;
  final String languageCode;
  final String countryCode;
  final String currencySymbol;
  final String currencyCode;
  final String currencyName;
  const Language(
    this.id,
    this.flag,
    this.name,
    this.languageCode,
    this.countryCode,
    this.currencySymbol,
    this.currencyCode,
    this.currencyName,
  );
  static List<Language> languageList = [
    Language(
      1,
      "🇺🇸",
      "English",
      "en",
      'US',
      '\$',
      'USD',
      'United States Dollar',
    ),
    Language(
      2,
      "🇮🇩",
      "Bahasa Indonesia",
      "id",
      'ID',
      'Rp',
      'IDR',
      'Indonesian Rupiah',
    ),
    Language(3, "🇸🇦", "العربية", "ar", 'SA', '\u20C1', 'SAR', 'Saudi Riyal'),
    // Language(4, "🇩🇪", "Deutsch", "de", 'DE', '€', 'EUR', 'Euro'),
    // Language(5, "🇪🇸", "Español", "es", 'ES', '€', 'EUR', 'Euro'),
    // Language(6, "🇫🇷", "Français", "fr", 'FR', '€', 'EUR', 'Euro'),
    // Language(7, "🇮🇳", "हिन्दी", "hi", 'IN', '₹', 'INR', 'Indian Rupee'),
    // Language(8, "🇯🇵", "日本語", "ja", 'JP', '¥', 'JPY', 'Japanese Yen'),
    // Language(9, "🇰🇷", "한국어", "ko", 'KR', '₩', 'KRW', 'South Korean Won'),
    // Language(10, "🇵🇹", "Português", "pt", 'PT', '€', 'EUR', 'Euro'),
    // Language(
    //     11, "🇷🇺", "Русский язык", "ru", 'RU', 'руб', 'RUB', 'Russian Ruble'),
    // Language(12, "🇹🇷", "Türkçe", "tr", 'TR', '₺', 'TRY', 'Turkish Lira'),
    // Language(
    //     13, "🇻🇳", "Tiếng Việt", "vi", 'VN', '₫', 'VND', 'Vietnamese Dong'),
    // Language(14, "🇨🇳", "中文", "zh", 'CN', '¥', 'CNY', 'Chinese Yuan'),
    // Language(15, "🇳🇵", "नेपाली", "ne", 'NP', 'रु', 'NPR', 'Nepali Rupee'),
  ];

  static Language? byLocale(String locale) {
    for (final language in languageList) {
      if ('${language.languageCode}_${language.countryCode}' == locale) {
        return language;
      }
    }
    return null;
  }
}
