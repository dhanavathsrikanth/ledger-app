import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/utils/formatters.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class ExportService {
  String buildCsv({
    required List<TransactionModel> transactions,
    required String Function(String id) categoryName,
    required String Function(String? id) subcategoryName,
  }) {
    final buf = StringBuffer();
    buf.writeln(
      'ID,Date,Title,Type,Category,Subcategory,Amount,PaymentMethod,Recurring,Note',
    );
    for (final tx in transactions) {
      final date = AppFormatters.formatIsoDate(tx.date);
      final title = _csvEscape(tx.title);
      final cat = _csvEscape(categoryName(tx.categoryId));
      final sub = _csvEscape(
        tx.subcategoryId != null ? subcategoryName(tx.subcategoryId) : '',
      );
      final note = _csvEscape(tx.note ?? '');
      buf.writeln(
        '${tx.id},$date,$title,${tx.type},$cat,$sub,${tx.amount.toStringAsFixed(2)},${_csvEscape(tx.paymentMethod)},${tx.isRecurring},$note',
      );
    }
    return buf.toString();
  }

  String buildSummaryText({
    required List<TransactionModel> transactions,
    required String currencySymbol,
    required String Function(String id) categoryName,
    required String Function(String? id) subcategoryName,
  }) {
    double income = 0;
    double expense = 0;
    for (final tx in transactions) {
      if (tx.isIncome) {
        income += tx.amount;
      } else {
        expense += tx.amount;
      }
    }

    final buf = StringBuffer();
    buf.writeln('=== LEDGER FINANCIAL SUMMARY ===');
    buf.writeln('Generated: ${DateTime.now().toIso8601String()}');
    buf.writeln('Transactions: ${transactions.length}');
    buf.writeln(
      'Total Inflows: ${AppFormatters.formatCurrency(income, symbol: currencySymbol)}',
    );
    buf.writeln(
      'Total Outflows: ${AppFormatters.formatCurrency(expense, symbol: currencySymbol)}',
    );
    buf.writeln(
      'Net Balance: ${AppFormatters.formatCurrency(income - expense, symbol: currencySymbol)}',
    );
    buf.writeln('\n--- TRANSACTIONS ---');
    for (final tx in transactions) {
      final sign = tx.isIncome ? '+' : '-';
      final catLabel = tx.subcategoryId != null &&
              subcategoryName(tx.subcategoryId).isNotEmpty
          ? '${categoryName(tx.categoryId)} › ${subcategoryName(tx.subcategoryId)}'
          : categoryName(tx.categoryId);
      buf.writeln(
        '${AppFormatters.formatIsoDate(tx.date)} | $sign${AppFormatters.formatCurrency(tx.amount, symbol: currencySymbol)} | ${tx.title} ($catLabel) [${tx.paymentMethod}]',
      );
    }
    return buf.toString();
  }

  String buildJsonBackup({
    required List<TransactionModel> transactions,
    required List<CategoryModel> categories,
    required BudgetConfigModel budgetConfig,
  }) {
    final payload = {
      'exported_at': DateTime.now().toIso8601String(),
      'version': 2,
      'budget_config': budgetConfig.toJson(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'transactions': transactions.map((t) => t.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<void> exportCsv({
    required List<TransactionModel> transactions,
    required String Function(String id) categoryName,
    required String Function(String? id) subcategoryName,
  }) async {
    final csv = buildCsv(
      transactions: transactions,
      categoryName: categoryName,
      subcategoryName: subcategoryName,
    );
    await _shareFile('ledger_export.csv', csv, 'text/csv', 'Ledger CSV Export');
  }

  Future<void> exportSummaryText({
    required List<TransactionModel> transactions,
    required String currencySymbol,
    required String Function(String id) categoryName,
    required String Function(String? id) subcategoryName,
  }) async {
    final txt = buildSummaryText(
      transactions: transactions,
      currencySymbol: currencySymbol,
      categoryName: categoryName,
      subcategoryName: subcategoryName,
    );
    await _shareFile(
      'ledger_summary.txt',
      txt,
      'text/plain',
      'Ledger Summary Report',
    );
  }

  Future<void> exportJsonBackup({
    required List<TransactionModel> transactions,
    required List<CategoryModel> categories,
    required BudgetConfigModel budgetConfig,
  }) async {
    final jsonStr = buildJsonBackup(
      transactions: transactions,
      categories: categories,
      budgetConfig: budgetConfig,
    );
    await _shareFile(
      'ledger_backup.json',
      jsonStr,
      'application/json',
      'Ledger JSON Backup',
    );
  }

  Future<void> _shareFile(
    String fileName,
    String content,
    String mimeType,
    String subject,
  ) async {
    if (kIsWeb) {
      final bytes = Uint8List.fromList(utf8.encode(content));
      await Share.shareXFiles(
        [XFile.fromData(bytes, mimeType: mimeType, name: fileName)],
        subject: subject,
      );
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(content);
    await Share.shareXFiles([XFile(file.path)], subject: subject);
  }

  String _csvEscape(String value) {
    final escaped = value.replaceAll('"', '""');
    if (escaped.contains(',') ||
        escaped.contains('\n') ||
        escaped.contains('"')) {
      return '"$escaped"';
    }
    return escaped;
  }
}
