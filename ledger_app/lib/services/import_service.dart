import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import 'receipt_scanner_service.dart';

class ParsedJsonBackup {
  final DateTime? exportedAt;
  final int version;
  final List<TransactionModel> transactions;
  final List<CategoryModel> categories;
  final BudgetConfigModel? budgetConfig;

  const ParsedJsonBackup({
    this.exportedAt,
    required this.version,
    required this.transactions,
    required this.categories,
    this.budgetConfig,
  });

  List<CategoryModel> get customCategories =>
      categories.where((c) => !c.isDefault).toList();
}

class CsvTable {
  final List<String> headers;
  final List<List<String>> rows;

  const CsvTable({required this.headers, required this.rows});
}

class CsvColumnMapping {
  final int? dateCol;
  final int? titleCol;
  final int? amountCol;
  final int? debitCol;
  final int? creditCol;
  final int? typeCol;
  final int? categoryCol;
  final int? subcategoryCol;
  final int? paymentMethodCol;
  final int? noteCol;

  const CsvColumnMapping({
    this.dateCol,
    this.titleCol,
    this.amountCol,
    this.debitCol,
    this.creditCol,
    this.typeCol,
    this.categoryCol,
    this.subcategoryCol,
    this.paymentMethodCol,
    this.noteCol,
  });

  bool get hasAmountSource =>
      amountCol != null || debitCol != null || creditCol != null;

  bool get isValid => dateCol != null && titleCol != null && hasAmountSource;

  CsvColumnMapping copyWith({
    int? dateCol,
    bool clearDate = false,
    int? titleCol,
    bool clearTitle = false,
    int? amountCol,
    bool clearAmount = false,
    int? debitCol,
    bool clearDebit = false,
    int? creditCol,
    bool clearCredit = false,
    int? typeCol,
    bool clearType = false,
    int? categoryCol,
    bool clearCategory = false,
    int? subcategoryCol,
    bool clearSubcategory = false,
    int? paymentMethodCol,
    bool clearPayment = false,
    int? noteCol,
    bool clearNote = false,
  }) {
    return CsvColumnMapping(
      dateCol: clearDate ? null : (dateCol ?? this.dateCol),
      titleCol: clearTitle ? null : (titleCol ?? this.titleCol),
      amountCol: clearAmount ? null : (amountCol ?? this.amountCol),
      debitCol: clearDebit ? null : (debitCol ?? this.debitCol),
      creditCol: clearCredit ? null : (creditCol ?? this.creditCol),
      typeCol: clearType ? null : (typeCol ?? this.typeCol),
      categoryCol: clearCategory ? null : (categoryCol ?? this.categoryCol),
      subcategoryCol:
          clearSubcategory ? null : (subcategoryCol ?? this.subcategoryCol),
      paymentMethodCol:
          clearPayment ? null : (paymentMethodCol ?? this.paymentMethodCol),
      noteCol: clearNote ? null : (noteCol ?? this.noteCol),
    );
  }
}

class CsvImportPreview {
  final List<TransactionModel> transactions;
  final int skippedRows;

  const CsvImportPreview({
    required this.transactions,
    required this.skippedRows,
  });
}

class ImportService {
  final ReceiptScannerService _classifier = ReceiptScannerService();
  final Uuid _uuid = const Uuid();

  // ===========================================================================
  // JSON VAULT RESTORE
  // ===========================================================================

  ParsedJsonBackup parseJsonBackup(String raw) {
    final decoded = jsonDecode(raw.trim());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object.');
    }
    if (!decoded.containsKey('transactions')) {
      throw const FormatException(
        'Invalid Ledger backup: missing "transactions" array.',
      );
    }

    final rawTxs = decoded['transactions'];
    if (rawTxs is! List) {
      throw const FormatException('"transactions" must be a JSON list.');
    }
    final txs = rawTxs
        .whereType<Map>()
        .map((e) => TransactionModel.fromJson(Map<String, dynamic>.from(e)))
        .where((t) => t.title.isNotEmpty && t.amount >= 0)
        .toList();

    final rawCats = decoded['categories'];
    final cats = <CategoryModel>[];
    if (rawCats is List) {
      for (final item in rawCats.whereType<Map>()) {
        cats.add(CategoryModel.fromJson(Map<String, dynamic>.from(item)));
      }
    }

    BudgetConfigModel? budget;
    if (decoded['budget_config'] is Map) {
      budget = BudgetConfigModel.fromJson(
        Map<String, dynamic>.from(decoded['budget_config'] as Map),
      );
    }

    final exportedAt = decoded['exported_at'] != null
        ? DateTime.tryParse(decoded['exported_at'].toString())
        : null;

    return ParsedJsonBackup(
      exportedAt: exportedAt,
      version: (decoded['version'] as num?)?.toInt() ?? 1,
      transactions: txs,
      categories: cats,
      budgetConfig: budget,
    );
  }

  // ===========================================================================
  // RFC-4180 CSV PARSER & SMART BANK MAPPER
  // ===========================================================================

  CsvTable parseCsvTable(String raw) {
    final clean = raw.replaceFirst('\uFEFF', '').trim();
    if (clean.isEmpty) {
      throw const FormatException('CSV file is empty.');
    }

    final List<List<String>> rows = [];
    List<String> currentRow = [];
    final StringBuffer field = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < clean.length; i++) {
      final ch = clean[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < clean.length && clean[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          currentRow.add(field.toString().trim());
          field.clear();
        } else if (ch == '\r') {
          continue;
        } else if (ch == '\n') {
          currentRow.add(field.toString().trim());
          field.clear();
          if (currentRow.any((c) => c.isNotEmpty)) {
            rows.add(currentRow);
          }
          currentRow = [];
        } else {
          field.write(ch);
        }
      }
    }

    currentRow.add(field.toString().trim());
    if (currentRow.any((c) => c.isNotEmpty)) {
      rows.add(currentRow);
    }

    if (rows.length < 2) {
      throw const FormatException(
        'CSV must include a header row and at least one data row.',
      );
    }

    return CsvTable(headers: rows.first, rows: rows.sublist(1));
  }

  CsvColumnMapping autoDetectMapping(List<String> headers) {
    int? find(List<String> keywords) {
      for (int i = 0; i < headers.length; i++) {
        final h = headers[i].toLowerCase().trim();
        if (keywords.any((k) => h == k || h.contains(k))) {
          return i;
        }
      }
      return null;
    }

    final dateCol = find(['txn date', 'transaction date', 'value date', 'date', 'posted']);
    final titleCol = find([
      'title',
      'narration',
      'particulars',
      'description',
      'remarks',
      'merchant',
      'details',
    ]);
    final debitCol = find(['debit', 'withdrawal', 'dr amt', 'paid out']);
    final creditCol = find(['credit', 'deposit', 'cr amt', 'paid in']);
    final amountCol = (debitCol == null && creditCol == null)
        ? find(['amount', 'amt', 'value'])
        : find(['amount']);
    final typeCol = find(['type', 'dr/cr', 'cr/dr', 'txn type']);
    final categoryCol = find(['category']);
    final subcategoryCol = find(['subcategory', 'sub_category', 'sub category']);
    final paymentCol = find(['paymentmethod', 'payment method', 'payment mode', 'mode']);
    final noteCol = find(['note', 'memo', 'comment']);

    return CsvColumnMapping(
      dateCol: dateCol,
      titleCol: titleCol,
      amountCol: amountCol,
      debitCol: debitCol,
      creditCol: creditCol,
      typeCol: typeCol,
      categoryCol: categoryCol,
      subcategoryCol: subcategoryCol,
      paymentMethodCol: paymentCol,
      noteCol: noteCol,
    );
  }

  CsvImportPreview mapCsvToTransactions({
    required CsvTable table,
    required CsvColumnMapping mapping,
    required List<CategoryModel> existingCategories,
  }) {
    if (!mapping.isValid) {
      return CsvImportPreview(transactions: const [], skippedRows: table.rows.length);
    }

    final Map<String, CategoryModel> catByName = {
      for (final c in existingCategories) c.name.toLowerCase(): c,
    };

    final List<TransactionModel> result = [];
    int skipped = 0;

    for (final row in table.rows) {
      String cell(int? idx) =>
          (idx != null && idx >= 0 && idx < row.length) ? row[idx].trim() : '';

      final rawTitle = cell(mapping.titleCol);
      final rawDate = cell(mapping.dateCol);
      if (rawTitle.isEmpty || rawDate.isEmpty) {
        skipped++;
        continue;
      }

      final parsedDate = _parseFlexibleDate(rawDate);
      if (parsedDate == null) {
        skipped++;
        continue;
      }

      double? amount;
      String type = 'expense';

      if (mapping.debitCol != null || mapping.creditCol != null) {
        final debitVal = _parseAmount(cell(mapping.debitCol));
        final creditVal = _parseAmount(cell(mapping.creditCol));
        if (debitVal != null && debitVal > 0) {
          amount = debitVal;
          type = 'expense';
        } else if (creditVal != null && creditVal > 0) {
          amount = creditVal;
          type = 'income';
        }
      }

      if (amount == null && mapping.amountCol != null) {
        final rawAmtStr = cell(mapping.amountCol);
        final parsedAmt = _parseAmount(rawAmtStr, allowNegative: true);
        if (parsedAmt != null && parsedAmt != 0) {
          if (parsedAmt < 0) {
            amount = parsedAmt.abs();
            type = 'expense';
          } else {
            amount = parsedAmt;
            final typeCell = cell(mapping.typeCol).toLowerCase();
            if (typeCell.contains('inc') ||
                typeCell == 'cr' ||
                typeCell.contains('credit') ||
                typeCell.contains('deposit')) {
              type = 'income';
            } else if (typeCell.contains('exp') ||
                typeCell == 'dr' ||
                typeCell.contains('debit')) {
              type = 'expense';
            }
          }
        }
      }

      if (amount == null || amount <= 0) {
        skipped++;
        continue;
      }

      // Resolve Category & Subcategory (explicit column first, else smart heuristic)
      String categoryId = type == 'income' ? 'other_income' : 'gifts';
      String? subcategoryId;

      final catText = cell(mapping.categoryCol).toLowerCase();
      final subText = cell(mapping.subcategoryCol).toLowerCase();

      if (catText.isNotEmpty && catByName.containsKey(catText)) {
        final matched = catByName[catText]!;
        if (matched.isSubcategory && matched.parentId != null) {
          categoryId = matched.parentId!;
          subcategoryId = matched.id;
        } else {
          categoryId = matched.id;
        }
      }
      if (subText.isNotEmpty && catByName.containsKey(subText)) {
        final matchedSub = catByName[subText]!;
        if (matchedSub.isSubcategory) {
          subcategoryId = matchedSub.id;
          if (matchedSub.parentId != null) categoryId = matchedSub.parentId!;
        }
      }

      // Smart narration heuristic if no explicit category matched
      final heuristic = _classifier.parseReceiptText(rawTitle);
      if (catText.isEmpty && type == 'expense' && heuristic.suggestedCategoryId != null) {
        categoryId = heuristic.suggestedCategoryId!;
        subcategoryId ??= heuristic.suggestedSubcategoryId;
      }

      // Payment mode
      String paymentMethod = cell(mapping.paymentMethodCol);
      if (paymentMethod.isEmpty) {
        paymentMethod = _inferPaymentMethod(rawTitle, heuristic.paymentMethod);
      }

      final note = cell(mapping.noteCol);

      result.add(
        TransactionModel(
          id: 'tx-imp-${DateTime.now().millisecondsSinceEpoch}-${_uuid.v4().substring(0, 5)}',
          title: rawTitle,
          amount: amount,
          type: type,
          categoryId: categoryId,
          subcategoryId: subcategoryId,
          date: parsedDate,
          paymentMethod: paymentMethod,
          note: note.isEmpty ? null : note,
        ),
      );
    }

    return CsvImportPreview(transactions: result, skippedRows: skipped);
  }

  String _inferPaymentMethod(String narration, String? fallback) {
    final lower = narration.toLowerCase();
    if (lower.contains('upi') ||
        lower.contains('gpay') ||
        lower.contains('phonepe') ||
        lower.contains('paytm')) {
      return 'UPI';
    }
    if (lower.contains('neft') ||
        lower.contains('imps') ||
        lower.contains('rtgs')) {
      return 'Bank Transfer';
    }
    if (lower.contains('pos') || lower.contains('debit')) return 'Debit Card';
    if (lower.contains('credit') || lower.contains('cc ')) return 'Credit Card';
    if (lower.contains('atm') || lower.contains('cash')) return 'Cash';
    return fallback ?? 'Bank Transfer';
  }

  double? _parseAmount(String raw, {bool allowNegative = false}) {
    if (raw.isEmpty) return null;
    final cleaned = raw.replaceAll(RegExp(r'[₹\$€£,\s]'), '');
    final val = double.tryParse(cleaned);
    if (val == null) return null;
    if (!allowNegative && val < 0) return null;
    return val;
  }

  DateTime? _parseFlexibleDate(String raw) {
    final trimmed = raw.trim();
    final iso = DateTime.tryParse(trimmed);
    if (iso != null) return iso;

    final dmy = RegExp(r'^(\d{1,2})[/\-](\d{1,2})[/\-](\d{2,4})').firstMatch(trimmed);
    if (dmy != null) {
      final d = int.tryParse(dmy.group(1)!);
      final m = int.tryParse(dmy.group(2)!);
      var y = int.tryParse(dmy.group(3)!);
      if (d != null && m != null && y != null) {
        if (y < 100) y += 2000;
        if (m >= 1 && m <= 12 && d >= 1 && d <= 31) {
          return DateTime(y, m, d);
        }
      }
    }

    const months = {
      'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
      'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
    };
    final dMonY =
        RegExp(r'^(\d{1,2})[\s\-]([A-Za-z]{3})[\s\-](\d{2,4})').firstMatch(trimmed);
    if (dMonY != null) {
      final d = int.tryParse(dMonY.group(1)!);
      final m = months[dMonY.group(2)!.toLowerCase()];
      var y = int.tryParse(dMonY.group(3)!);
      if (d != null && m != null && y != null) {
        if (y < 100) y += 2000;
        return DateTime(y, m, d);
      }
    }

    return null;
  }
}
