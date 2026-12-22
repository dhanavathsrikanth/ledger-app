import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ledger/core/constants/default_categories.dart';
import 'package:ledger/models/budget_model.dart';
import 'package:ledger/models/category_model.dart';
import 'package:ledger/models/transaction_model.dart';
import 'package:ledger/providers/ledger_provider.dart';
import 'package:ledger/services/audit_log_service.dart';
import 'package:ledger/services/export_service.dart';
import 'package:ledger/services/import_service.dart';
import 'package:ledger/services/receipt_scanner_service.dart';

void main() {
  group('DefaultCategories taxonomy', () {
    test('has unique IDs and valid parent links for every subcategory', () {
      final byId = <String, CategoryModel>{};
      for (final c in DefaultCategories.all) {
        expect(byId.containsKey(c.id), isFalse, reason: 'Duplicate ID: ${c.id}');
        byId[c.id] = c;
      }

      final topLevel = DefaultCategories.all.where((c) => !c.isSubcategory);
      final subs = DefaultCategories.all.where((c) => c.isSubcategory);

      expect(topLevel.where((c) => c.isExpense).length, greaterThanOrEqualTo(14));
      expect(topLevel.where((c) => c.isIncome).length, greaterThanOrEqualTo(6));
      expect(subs.length, greaterThanOrEqualTo(75));

      for (final sub in subs) {
        final parent = byId[sub.parentId];
        expect(parent, isNotNull, reason: 'Missing parent for ${sub.id}');
        expect(parent!.type, equals(sub.type),
            reason: 'Type mismatch for ${sub.id}');
        expect(parent.isSubcategory, isFalse);
      }
    });
  });

  group('Models JSON serialization', () {
    test('TransactionModel round-trips with subcategoryId', () {
      final tx = TransactionModel(
        id: 'tx-1',
        title: 'Swiggy Dinner',
        amount: 420.50,
        type: 'expense',
        categoryId: 'food',
        subcategoryId: 'food_delivery',
        date: DateTime(2026, 12, 22),
        paymentMethod: 'UPI',
        isRecurring: false,
      );

      final json = tx.toJson(overrideUserId: 'user-1');
      final decoded = TransactionModel.fromJson(json);

      expect(decoded.id, 'tx-1');
      expect(decoded.categoryId, 'food');
      expect(decoded.subcategoryId, 'food_delivery');
      expect(decoded.amount, 420.50);
      expect(decoded.paymentMethod, 'UPI');
    });
  });

  group('ReceiptScannerService parser', () {
    test('extracts merchant, total amount, payment mode, and category', () {
      final scanner = ReceiptScannerService();
      const sample = '''
      SWIGGY INSTAMART
      Invoice #9921
      PAID VIA UPI: GPay
      Date: 22/12/2026
      Grand Total: Rs. 645.00
      ''';

      final parsed = scanner.parseReceiptText(sample);
      expect(parsed.merchant, 'SWIGGY INSTAMART');
      expect(parsed.amount, 645.00);
      expect(parsed.paymentMethod, 'UPI');
      expect(parsed.suggestedCategoryId, 'food');
      expect(parsed.suggestedSubcategoryId, 'food_delivery');
      expect(parsed.date, DateTime(2026, 12, 22));
    });

    test('extracts merchant, amount, and date from UPI payment screenshot text',
        () {
      final scanner = ReceiptScannerService();
      const upiSample = '''
      Payment Successful
      Paid to Blue Tokai Coffee Roasters
      ₹340.00
      PAID VIA UPI: PhonePe
      2026-12-22
      ''';

      final parsed = scanner.parseReceiptText(upiSample);
      expect(parsed.merchant, 'Blue Tokai Coffee Roasters');
      expect(parsed.amount, 340.00);
      expect(parsed.paymentMethod, 'UPI');
      expect(parsed.suggestedCategoryId, 'food');
      expect(parsed.suggestedSubcategoryId, 'food_coffee');
      expect(parsed.date, DateTime(2026, 12, 22));
    });
  });

  group('ExportService builders', () {
    test('builds valid CSV, summary text, and JSON backup', () {
      final export = ExportService();
      final txs = [
        TransactionModel(
          id: 'tx-1',
          title: 'Blue Tokai, Coffee',
          amount: 340,
          type: 'expense',
          categoryId: 'food',
          subcategoryId: 'food_coffee',
          date: DateTime(2026, 12, 22),
          paymentMethod: 'UPI',
          note: 'Cold brew',
        ),
      ];

      final csv = export.buildCsv(
        transactions: txs,
        categoryName: (_) => 'Food & Dining',
        subcategoryName: (_) => 'Coffee, Tea & Bakery',
      );
      expect(csv, contains('"Blue Tokai, Coffee"'));
      expect(csv, contains('"Coffee, Tea & Bakery"'));

      final txt = export.buildSummaryText(
        transactions: txs,
        currencySymbol: '₹',
        categoryName: (_) => 'Food & Dining',
        subcategoryName: (_) => 'Coffee, Tea & Bakery',
      );
      expect(txt, contains('LEDGER FINANCIAL SUMMARY'));
      expect(txt, contains('Food & Dining › Coffee, Tea & Bakery'));

      final jsonStr = export.buildJsonBackup(
        transactions: txs,
        categories: DefaultCategories.all.take(2).toList(),
        budgetConfig: const BudgetConfigModel(totalBudget: 25000),
      );
      expect(jsonStr, contains('"total_budget": 25000.0'));
      expect(jsonStr, contains('"Blue Tokai, Coffee"'));

      // Round-trip restore
      final importer = ImportService();
      final restored = importer.parseJsonBackup(jsonStr);
      expect(restored.transactions.length, 1);
      expect(restored.transactions.first.title, 'Blue Tokai, Coffee');
      expect(restored.transactions.first.subcategoryId, 'food_coffee');
      expect(restored.budgetConfig?.totalBudget, 25000);
    });
  });

  group('ImportService bank CSV parser', () {
    test('auto-detects Debit/Credit bank statement and categorizes UPI rows', () {
      final importer = ImportService();
      const csv = '''Txn Date,Narration,Debit,Credit
22/12/2026,"UPI/SWIGGY/Order 123, Lunch",450.00,
21/12/2026,NEFT SALARY CREDIT,,55000.00
''';
      final table = importer.parseCsvTable(csv);
      final mapping = importer.autoDetectMapping(table.headers);
      expect(mapping.isValid, isTrue);

      final preview = importer.mapCsvToTransactions(
        table: table,
        mapping: mapping,
        existingCategories: DefaultCategories.all,
      );
      expect(preview.transactions.length, 2);
      expect(preview.skippedRows, 0);

      final exp = preview.transactions[0];
      expect(exp.isExpense, isTrue);
      expect(exp.amount, 450.00);
      expect(exp.paymentMethod, 'UPI');
      expect(exp.categoryId, 'food');
      expect(exp.subcategoryId, 'food_delivery');

      final inc = preview.transactions[1];
      expect(inc.isIncome, isTrue);
      expect(inc.amount, 55000.00);
      expect(inc.paymentMethod, 'Bank Transfer');
    });
  });

  group('Split Transactions', () {
    test('serializes and deserializes TransactionSplit list cleanly', () {
      final tx = TransactionModel(
        id: 'tx-split-1',
        title: 'Supermarket Bill',
        amount: 2000,
        type: 'expense',
        categoryId: 'food',
        subcategoryId: 'food_groceries',
        date: DateTime(2026, 12, 23),
        paymentMethod: 'UPI',
        splits: const [
          TransactionSplit(
            categoryId: 'food',
            subcategoryId: 'food_groceries',
            amount: 1400,
          ),
          TransactionSplit(
            categoryId: 'shopping',
            subcategoryId: 'shopping_home_decor',
            amount: 600,
          ),
        ],
      );

      expect(tx.isSplit, isTrue);
      final json = tx.toJson(overrideUserId: 'u1');
      final decoded = TransactionModel.fromJson(json);

      expect(decoded.isSplit, isTrue);
      expect(decoded.splits.length, 2);
      expect(decoded.splits[0].amount, 1400);
      expect(decoded.splits[0].subcategoryId, 'food_groceries');
      expect(decoded.splits[1].amount, 600);
      expect(decoded.splits[1].subcategoryId, 'shopping_home_decor');
    });
  });

  group('Recurring Bills Engine', () {
    test('detects due recurring bill and clears after 1-tap confirmation',
        () async {
      SharedPreferences.setMockInitialValues({
        'pref_onboarding_seen': true,
        'pref_guest_mode': true,
      });
      final provider = LedgerProvider();
      await provider.initialize();

      final lastMonth = DateTime.now().subtract(const Duration(days: 32));
      await provider.addOrUpdateTransaction(
        TransactionModel(
          id: 'tx-rent-prev',
          title: 'Apartment Rent',
          amount: 18000,
          type: 'expense',
          categoryId: 'housing',
          subcategoryId: 'housing_rent',
          date: lastMonth,
          paymentMethod: 'Bank Transfer',
          isRecurring: true,
          recurringFrequency: 'monthly',
        ),
      );

      final due = provider.dueRecurringBills;
      expect(due.length, 1);
      expect(due.first.template.title, 'Apartment Rent');

      await provider.confirmRecurringBill(due.first);
      expect(provider.transactions.length, 2);
      expect(provider.dueRecurringBills, isEmpty);
    });
  });

  group('Subcategory-Level Budget Ceilings', () {
    test('tracks subcategory spend separately from sibling subcategories',
        () async {
      SharedPreferences.setMockInitialValues({
        'pref_onboarding_seen': true,
        'pref_guest_mode': true,
      });
      final provider = LedgerProvider();
      await provider.initialize();

      await provider.addOrUpdateTransaction(
        TransactionModel(
          id: 'tx-sub-1',
          title: 'Swiggy Dinner',
          amount: 500,
          type: 'expense',
          categoryId: 'food',
          subcategoryId: 'food_delivery',
          date: DateTime.now(),
        ),
      );
      await provider.addOrUpdateTransaction(
        TransactionModel(
          id: 'tx-sub-2',
          title: 'Weekly Groceries',
          amount: 1200,
          type: 'expense',
          categoryId: 'food',
          subcategoryId: 'food_groceries',
          date: DateTime.now(),
        ),
      );

      expect(provider.spendForCategoryInCycle('food_delivery'), 500);
      expect(provider.spendForCategoryInCycle('food_groceries'), 1200);
      expect(provider.spendForCategoryInCycle('food'), 1700);
    });
  });

  group('Proactive Budget Nudges', () {
    test('emits critical and warning nudges when ceilings are crossed',
        () async {
      SharedPreferences.setMockInitialValues({
        'pref_onboarding_seen': true,
        'pref_guest_mode': true,
      });
      final provider = LedgerProvider();
      await provider.initialize();

      await provider.saveBudgetConfig(
        const BudgetConfigModel(
          totalBudget: 10000,
          categoryBudgets: {'food_delivery': 1000},
        ),
      );

      await provider.addOrUpdateTransaction(
        TransactionModel(
          id: 'tx-nudge-1',
          title: 'Zomato Feast',
          amount: 1500,
          type: 'expense',
          categoryId: 'food',
          subcategoryId: 'food_delivery',
          date: DateTime.now(),
        ),
      );

      final nudges = provider.budgetNudges;
      expect(nudges.any((n) => n.id == 'cat_over_food_delivery' && n.isCritical),
          isTrue);
      expect(nudges.any((n) => n.id == 'daily_pace'), isTrue);
    });
  });

  group('AuditLogService', () {
    test('records and retrieves platform action logs', () async {
      SharedPreferences.setMockInitialValues({});
      await AuditLogService.instance.log(
        action: 'Budget Config Saved',
        category: 'budget',
        details: 'Ceiling updated to ₹25000',
      );
      final logs = await AuditLogService.instance.fetchLogs();
      expect(logs.length, 1);
      expect(logs.first.action, 'Budget Config Saved');
      expect(logs.first.category, 'budget');
    });
  });
}
