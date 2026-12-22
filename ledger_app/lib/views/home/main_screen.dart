import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../services/native_widget_service.dart';
import '../scanner/receipt_scan_launcher.dart';
import '../transactions/add_edit_transaction_dialog.dart';
import 'tabs/budgets_tab.dart';
import 'tabs/ledger_tab.dart';
import 'tabs/overview_tab.dart';
import 'tabs/reports_tab.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    NativeWidgetService.listenForShortcuts(_handleShortcut);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final initial = await NativeWidgetService.getInitialShortcut();
      if (initial != null && mounted) {
        _handleShortcut(initial);
      }
    });
  }

  void _handleShortcut(String shortcut) {
    if (!mounted) return;
    if (shortcut == 'add_expense') {
      AddEditTransactionDialog.show(context, initialType: 'expense');
    } else if (shortcut == 'scan_receipt') {
      ReceiptScanLauncher.show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      OverviewTab(
        onSeeAllTransactions: () => setState(() => _index = 1),
        onOpenBudgets: () => setState(() => _index = 2),
      ),
      const LedgerTab(),
      const BudgetsTab(),
      const ReportsTab(),
    ];

    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => AddEditTransactionDialog.show(context),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        tooltip: 'Add Income or Expense',
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outline,
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Overview',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Ledger',
            ),
            NavigationDestination(
              icon: Icon(Icons.savings_outlined),
              selectedIcon: Icon(Icons.savings_rounded),
              label: 'Budgets',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Reports',
            ),
          ],
        ),
      ),
    );
  }
}
