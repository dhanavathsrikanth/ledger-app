import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static String formatCurrency(
    double amount, {
    String symbol = '₹',
    bool showDecimals = false,
  }) {
    final isNegative = amount < 0;
    final absVal = amount.abs();
    final locale = symbol == '₹' ? 'en_IN' : 'en_US';
    final formatter = NumberFormat.currency(
      locale: locale,
      symbol: '',
      decimalDigits: showDecimals ? 2 : (absVal % 1 == 0 ? 0 : 2),
    );
    final formatted = formatter.format(absVal).trim();
    return '${isNegative ? '-' : ''}$symbol$formatted';
  }

  static String formatCompact(double amount, {String symbol = '₹'}) {
    final isNegative = amount < 0;
    final absVal = amount.abs();
    String result;
    if (symbol == '₹') {
      if (absVal >= 10000000) {
        result = '${(absVal / 10000000).toStringAsFixed(1)}Cr';
      } else if (absVal >= 100000) {
        result = '${(absVal / 100000).toStringAsFixed(1)}L';
      } else if (absVal >= 1000) {
        result = '${(absVal / 1000).toStringAsFixed(1)}K';
      } else {
        result = absVal.toStringAsFixed(0);
      }
    } else {
      result = NumberFormat.compact().format(absVal);
    }
    return '${isNegative ? '-' : ''}$symbol$result';
  }

  static String formatRelativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff == -1) return 'Tomorrow';
    if (date.year == now.year) {
      return DateFormat('EEE, MMM d').format(date);
    }
    return DateFormat('MMM d, yyyy').format(date);
  }

  static String formatMonthYear(DateTime date) {
    return DateFormat('MMMM yyyy').format(date);
  }

  static String formatIsoDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }
}
