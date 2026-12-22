class CurrencyOption {
  final String code;
  final String symbol;
  final String name;
  final String flag;

  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.name,
    required this.flag,
  });
}

class AppCurrencies {
  AppCurrencies._();

  static const List<CurrencyOption> all = [
    CurrencyOption(code: 'INR', symbol: '₹', name: 'Indian Rupee', flag: '🇮🇳'),
    CurrencyOption(code: 'USD', symbol: '\$', name: 'US Dollar', flag: '🇺🇸'),
    CurrencyOption(code: 'EUR', symbol: '€', name: 'Euro', flag: '🇪🇺'),
    CurrencyOption(code: 'GBP', symbol: '£', name: 'British Pound', flag: '🇬🇧'),
    CurrencyOption(code: 'AED', symbol: 'AED ', name: 'UAE Dirham', flag: '🇦🇪'),
    CurrencyOption(code: 'SGD', symbol: 'S\$', name: 'Singapore Dollar', flag: '🇸🇬'),
    CurrencyOption(code: 'AUD', symbol: 'A\$', name: 'Australian Dollar', flag: '🇦🇺'),
    CurrencyOption(code: 'CAD', symbol: 'C\$', name: 'Canadian Dollar', flag: '🇨🇦'),
    CurrencyOption(code: 'JPY', symbol: '¥', name: 'Japanese Yen', flag: '🇯🇵'),
    CurrencyOption(code: 'CHF', symbol: 'CHF ', name: 'Swiss Franc', flag: '🇨🇭'),
    CurrencyOption(code: 'MYR', symbol: 'RM ', name: 'Malaysian Ringgit', flag: '🇲🇾'),
    CurrencyOption(code: 'SAR', symbol: 'SAR ', name: 'Saudi Riyal', flag: '🇸🇦'),
  ];

  static CurrencyOption bySymbol(String symbol) {
    return all.firstWhere(
      (c) => c.symbol.trim() == symbol.trim(),
      orElse: () => all.first,
    );
  }
}
