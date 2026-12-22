import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ledger/core/constants/app_theme.dart';
import 'package:ledger/models/transaction_model.dart';
import 'package:ledger/providers/ledger_provider.dart';
import 'package:ledger/views/auth/login_screen.dart';
import 'package:ledger/views/home/main_screen.dart';
import 'package:ledger/views/onboarding/onboarding_screen.dart';
import 'package:ledger/views/profile/screens/category_management_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'pref_onboarding_seen': true,
      'pref_guest_mode': true,
    });
  });

  Widget wrapWithProvider(LedgerProvider provider, Widget child) {
    return ChangeNotifierProvider<LedgerProvider>.value(
      value: provider,
      child: MaterialApp(
        theme: AppTheme.darkTheme(),
        home: child,
      ),
    );
  }

  testWidgets('OnboardingScreen renders slides and Guest Mode action',
      (tester) async {
    final provider = LedgerProvider();
    await tester.pumpWidget(wrapWithProvider(provider, const OnboardingScreen()));

    expect(find.text('Welcome to Ledger'), findsOneWidget);
    expect(find.text('Explore Offline in Guest Mode'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Smart Budgets & Visual Reports'), findsOneWidget);
  });

  testWidgets(
      'MainScreen navigates across all 4 tabs and adds a transaction with subcategory',
      (tester) async {
    final provider = LedgerProvider();
    await provider.initialize();
    await provider.addOrUpdateTransaction(
      TransactionModel(
        id: 'tx-test-1',
        title: 'Filter Coffee',
        amount: 65,
        type: 'expense',
        categoryId: 'food',
        subcategoryId: 'food_coffee',
        date: DateTime.now(),
        paymentMethod: 'UPI',
      ),
    );

    await tester.pumpWidget(wrapWithProvider(provider, const MainScreen()));
    await tester.pumpAndSettle();

    // Overview tab shows Net Vault Balance and seeded transaction
    expect(find.text('Net Vault Balance'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Filter Coffee'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Filter Coffee'), findsOneWidget);

    // Switch to Ledger tab and search
    await tester.tap(find.text('Ledger'));
    await tester.pumpAndSettle();
    expect(find.text('Filter Coffee'), findsOneWidget);

    // Switch to Budgets tab
    await tester.tap(find.text('Budgets'));
    await tester.pumpAndSettle();
    expect(find.text('Total Monthly Budget Ceiling'), findsOneWidget);

    // Switch to Reports tab
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Reports & Analytics'), findsOneWidget);
  });

  testWidgets('CategoryManagementScreen displays categories and subcategories',
      (tester) async {
    final provider = LedgerProvider();
    await provider.initialize();

    await tester.pumpWidget(
      wrapWithProvider(provider, const CategoryManagementScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Food & Dining'), findsOneWidget);
    await tester.tap(find.text('Food & Dining'));
    await tester.pumpAndSettle();
    expect(find.text('Groceries & Supermarket'), findsOneWidget);
    expect(find.text('Food Delivery'), findsOneWidget);
  });

  testWidgets('LoginScreen promotes Google OAuth as primary sign-in',
      (tester) async {
    final provider = LedgerProvider();
    await tester.pumpWidget(wrapWithProvider(provider, const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to Ledger'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Sign in with Email & Password'), findsOneWidget);
  });
}
