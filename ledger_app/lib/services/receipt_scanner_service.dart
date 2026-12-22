import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

class ParsedReceipt {
  final String rawText;
  final String? title;
  final String? merchant;
  final double? amount;
  final DateTime? date;
  final String? paymentMethod;
  final String? suggestedCategoryId;
  final String? suggestedSubcategoryId;

  const ParsedReceipt({
    required this.rawText,
    this.title,
    this.merchant,
    this.amount,
    this.date,
    this.paymentMethod,
    this.suggestedCategoryId,
    this.suggestedSubcategoryId,
  });
}

class ReceiptScannerService {
  final ImagePicker _picker = ImagePicker();

  Future<ParsedReceipt?> captureAndScanReceipt({
    required ImageSource source,
  }) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 1800,
    );
    if (file == null) return null;

    final inputImage = InputImage.fromFilePath(file.path);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      return parseReceiptText(recognized.text);
    } finally {
      await recognizer.close();
    }
  }

  ParsedReceipt parseReceiptText(String text) {
    final lines = text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final lower = text.toLowerCase();

    // 1. Merchant / Title heuristic (UPI 'Paid to ...' or first meaningful line)
    String? merchant;
    final paidToMatch = RegExp(
      r'(?:paid\s+to|transfer\s+to|to)\s+([A-Za-z0-9\s&\.\-]{2,40})',
      caseSensitive: false,
    ).firstMatch(text);
    if (paidToMatch != null) {
      merchant = paidToMatch.group(1)?.trim();
    }
    if (merchant == null || merchant.isEmpty) {
      for (final line in lines.take(5)) {
        if (line.length >= 3 &&
            !RegExp(r'^[\d\W]+$').hasMatch(line) &&
            !line.toLowerCase().contains('tax invoice') &&
            !line.toLowerCase().contains('receipt') &&
            !line.toLowerCase().contains('payment successful')) {
          merchant = line;
          break;
        }
      }
    }

    // 2. Amount heuristic: look for Total / Grand Total / Paid / Rs / INR / ₹
    double? amount;
    final totalPattern = RegExp(
      r'(?:grand\s*total|net\s*amount|total\s*payable|amount\s*paid|total)\s*[:\-]?\s*(?:rs\.?|inr|₹|\$|€|£)?\s*([\d,]+\.\d{1,2}|[\d,]+)',
      caseSensitive: false,
    );
    for (final line in lines.reversed) {
      final match = totalPattern.firstMatch(line);
      if (match != null) {
        final rawNum = match.group(1)?.replaceAll(',', '');
        final val = double.tryParse(rawNum ?? '');
        if (val != null && val > 0) {
          amount = val;
          break;
        }
      }
    }

    if (amount == null) {
      final currencyPattern = RegExp(
        r'(?:rs\.?|inr|₹|\$|€|£)\s*([\d,]+\.\d{1,2}|[\d,]+)',
        caseSensitive: false,
      );
      double maxFound = 0;
      for (final match in currencyPattern.allMatches(text)) {
        final val =
            double.tryParse(match.group(1)?.replaceAll(',', '') ?? '') ?? 0;
        if (val > maxFound) maxFound = val;
      }
      if (maxFound > 0) amount = maxFound;
    }

    // 3. Date heuristic (DD/MM/YYYY, YYYY-MM-DD, or DD MMM YYYY)
    DateTime? date;
    final isoMatch = RegExp(r'(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
    if (isoMatch != null) {
      final y = int.tryParse(isoMatch.group(1)!);
      final m = int.tryParse(isoMatch.group(2)!);
      final d = int.tryParse(isoMatch.group(3)!);
      if (y != null && m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        date = DateTime(y, m, d);
      }
    }
    if (date == null) {
      final dateMatch = RegExp(
        r'(\d{1,2})[/\-](\d{1,2})[/\-](\d{2,4})',
      ).firstMatch(text);
      if (dateMatch != null) {
        final d = int.tryParse(dateMatch.group(1)!) ?? 1;
        final m = int.tryParse(dateMatch.group(2)!) ?? 1;
        var y = int.tryParse(dateMatch.group(3)!) ?? DateTime.now().year;
        if (y < 100) y += 2000;
        if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
          date = DateTime(y, m, d);
        }
      }
    }

    // 4. Payment method heuristic
    String? paymentMethod;
    if (lower.contains('upi') ||
        lower.contains('gpay') ||
        lower.contains('phonepe') ||
        lower.contains('paytm')) {
      paymentMethod = 'UPI';
    } else if (lower.contains('credit card') || lower.contains('visa') || lower.contains('mastercard')) {
      paymentMethod = 'Credit Card';
    } else if (lower.contains('debit card')) {
      paymentMethod = 'Debit Card';
    } else if (lower.contains('cash')) {
      paymentMethod = 'Cash';
    }

    // 5. Category + Subcategory heuristic
    String? catId;
    String? subId;
    if (_hasAny(lower, ['swiggy', 'zomato', 'ubereats', 'doordash'])) {
      catId = 'food';
      subId = 'food_delivery';
    } else if (_hasAny(lower, ['starbucks', 'cafe', 'coffee', 'bakery', 'chai'])) {
      catId = 'food';
      subId = 'food_coffee';
    } else if (_hasAny(lower, ['mart', 'grocery', 'supermarket', 'bigbasket', 'blinkit', 'zepto'])) {
      catId = 'food';
      subId = 'food_groceries';
    } else if (_hasAny(lower, ['restaurant', 'dining', 'pizza', 'burger', 'tiffin', 'hotel'])) {
      catId = 'food';
      subId = 'food_restaurants';
    } else if (_hasAny(lower, ['uber', 'ola', 'rapido', 'cab', 'auto'])) {
      catId = 'transport';
      subId = 'transport_cab';
    } else if (_hasAny(lower, ['petrol', 'diesel', 'fuel', 'hpcl', 'bpcl', 'indian oil', 'shell'])) {
      catId = 'transport';
      subId = 'transport_fuel';
    } else if (_hasAny(lower, ['pharmacy', 'medical', 'apollo', 'medplus', 'clinic', 'hospital'])) {
      catId = 'healthcare';
      subId = 'healthcare_pharmacy';
    } else if (_hasAny(lower, ['electricity', 'bescom', 'tata power', 'broadband', 'jio', 'airtel'])) {
      catId = 'utilities';
      subId = 'utilities_electricity';
    } else if (_hasAny(lower, ['amazon', 'flipkart', 'myntra', 'zudio', 'mall', 'store'])) {
      catId = 'shopping';
      subId = 'shopping_online';
    }

    return ParsedReceipt(
      rawText: text,
      title: merchant,
      merchant: merchant,
      amount: amount,
      date: date,
      paymentMethod: paymentMethod,
      suggestedCategoryId: catId,
      suggestedSubcategoryId: subId,
    );
  }

  bool _hasAny(String haystack, List<String> needles) {
    return needles.any((n) => haystack.contains(n));
  }
}
