import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/ledger_provider.dart';
import '../../../widgets/category_icon_widget.dart';
import '../../../widgets/kpi_card.dart';
import '../../../widgets/transaction_card.dart';
import '../../profile/profile_screen.dart';
import '../../scanner/receipt_scan_launcher.dart';
import '../../transactions/add_edit_transaction_dialog.dart';

class OverviewTab extends StatefulWidget {
  final VoidCallback onSeeAllTransactions;
  final VoidCallback onOpenBudgets;

  const OverviewTab({
    super.key,
    required this.onSeeAllTransactions,
    required this.onOpenBudgets,
  });

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  bool _hideBalances = false;
  final Set<String> _dismissedNudges = {};

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _maskOrFormat(double amount, String sym, {bool compact = false}) {
    if (_hideBalances) return '$sym•••••';
    return compact
        ? AppFormatters.formatCompact(amount, symbol: sym)
        : AppFormatters.formatCurrency(amount, symbol: sym);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sym = provider.currencySymbol;
    final recent = provider.transactions.take(6).toList();
    final topSpend =
        provider.categorySpendBreakdown(cycleOnly: true).entries.take(5).toList();
    final totalBudget = provider.budgetConfig.totalBudget;
    final cycleExp = provider.cycleExpense;
    final budgetRatio =
        totalBudget > 0 ? (cycleExp / totalBudget).clamp(0.0, 1.0) : 0.0;
    final isOverBudget = totalBudget > 0 && cycleExp > totalBudget;

    return RefreshIndicator(
      onRefresh: () => provider.isAuthenticated
          ? provider.loadCloudData()
          : provider.loadLocalData(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
        children: [
          // Top Header: Greeting + Sync pill on left, OCR + Profile on top-right
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _greeting(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.textTheme.bodySmall?.color
                                ?.withValues(alpha: 0.72),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (provider.isAuthenticated
                                    ? AppColors.income
                                    : AppColors.primary)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: provider.isAuthenticated
                                      ? AppColors.income
                                      : AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                provider.isAuthenticated
                                    ? (provider.isRealtimeConnected
                                        ? 'Realtime Live'
                                        : 'Cloud Synced')
                                    : 'Local Vault',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: provider.isAuthenticated
                                      ? AppColors.income
                                      : AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      provider.displayName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: () => ReceiptScanLauncher.show(context),
                icon: const Icon(Icons.document_scanner_rounded, size: 20),
                tooltip: 'Scan Receipt (OCR)',
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.16),
                    child: Text(
                      provider.displayName.isNotEmpty
                          ? provider.displayName[0].toUpperCase()
                          : 'L',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hero Balance Card (Antigravity Light & Dark adaptive + privacy mask)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF1A2538), Color(0xFF121722)]
                    : const [Color(0xFF1E3A8A), Color(0xFF1E293B)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.35),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.homeGlow.withValues(
                    alpha: isDark ? 0.16 : 0.20,
                  ),
                  blurRadius: 28,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Net Vault Balance',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _hideBalances = !_hideBalances),
                      child: Icon(
                        _hideBalances
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        size: 16,
                        color: Colors.white60,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Savings ${provider.savingsRate.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: AppColors.primaryLight,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  _maskOrFormat(provider.totalBalance, sym),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        label: 'Cycle Inflows',
                        value: _maskOrFormat(provider.cycleIncome, sym),
                        icon: Icons.arrow_downward_rounded,
                        color: AppColors.income,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 32,
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _HeroMetric(
                        label: 'Cycle Outflows',
                        value: _maskOrFormat(cycleExp, sym),
                        icon: Icons.arrow_upward_rounded,
                        color: const Color(0xFFFDA4AF),
                      ),
                    ),
                  ],
                ),
                if (totalBudget > 0) ...[
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: widget.onOpenBudgets,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Monthly Budget Health',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.72),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              isOverBudget
                                  ? 'Exceeded (${(cycleExp / totalBudget * 100).toStringAsFixed(0)}%)'
                                  : '${(budgetRatio * 100).toStringAsFixed(0)}% used',
                              style: TextStyle(
                                color: isOverBudget
                                    ? const Color(0xFFFDA4AF)
                                    : AppColors.primaryLight,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: budgetRatio,
                            minHeight: 6,
                            backgroundColor: Colors.white.withValues(alpha: 0.14),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isOverBudget
                                  ? AppColors.expense
                                  : AppColors.primaryLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.04, end: 0),
          const SizedBox(height: 14),

          // Quick Actions Strip
          Row(
            children: [
              _QuickActionChip(
                icon: Icons.remove_circle_outline_rounded,
                label: 'Expense',
                color: AppColors.expense,
                onTap: () => AddEditTransactionDialog.show(
                  context,
                  initialType: 'expense',
                ),
              ),
              const SizedBox(width: 8),
              _QuickActionChip(
                icon: Icons.add_circle_outline_rounded,
                label: 'Income',
                color: AppColors.income,
                onTap: () => AddEditTransactionDialog.show(
                  context,
                  initialType: 'income',
                ),
              ),
              const SizedBox(width: 8),
              _QuickActionChip(
                icon: Icons.document_scanner_rounded,
                label: 'Scan',
                color: AppColors.primary,
                onTap: () => ReceiptScanLauncher.show(context),
              ),
              const SizedBox(width: 8),
              _QuickActionChip(
                icon: Icons.savings_outlined,
                label: 'Budgets',
                color: AppColors.secondary,
                onTap: widget.onOpenBudgets,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Due Recurring Bills & Salary Banner
          if (provider.dueRecurringBills.isNotEmpty) ...[
            _buildDueRecurringBanner(context, provider, theme, sym),
            const SizedBox(height: 14),
          ],

          // Proactive Budget & Pace Nudges
          ...provider.budgetNudges
              .where((n) => !_dismissedNudges.contains(n.id))
              .take(2)
              .map(
                (nudge) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _BudgetNudgeBanner(
                    title: nudge.title,
                    message: nudge.message,
                    isCritical: nudge.isCritical,
                    onTap: widget.onOpenBudgets,
                    onDismiss: () =>
                        setState(() => _dismissedNudges.add(nudge.id)),
                  ),
                ),
              ),

          // KPI Row
          Row(
            children: [
              Expanded(
                child: KpiCard(
                  label: 'Cycle Net',
                  value: _maskOrFormat(provider.cycleNet, sym, compact: true),
                  icon: Icons.swap_vert_rounded,
                  color: provider.cycleNet >= 0
                      ? AppColors.income
                      : AppColors.expense,
                  subtitle: provider.cycleNet >= 0
                      ? 'Surplus Cashflow'
                      : 'Deficit',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: widget.onOpenBudgets,
                  child: KpiCard(
                    label: totalBudget > 0 ? 'Monthly Ceiling' : '7-Day Velocity',
                    value: totalBudget > 0
                        ? _maskOrFormat(totalBudget, sym, compact: true)
                        : _maskOrFormat(
                            provider.weeklyCashflowVelocity,
                            sym,
                            compact: true,
                          ),
                    icon: totalBudget > 0
                        ? Icons.shield_outlined
                        : Icons.speed_rounded,
                    color: AppColors.secondary,
                    subtitle: totalBudget > 0
                        ? '${(cycleExp / totalBudget * 100).clamp(0, 999).toStringAsFixed(0)}% utilized'
                        : 'Tap to set budget',
                  ),
                ),
              ),
            ],
          ),

          if (topSpend.isNotEmpty) ...[
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Top Spending This Cycle',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${topSpend.length} categories',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: topSpend.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  final entry = topSpend[idx];
                  final cat = provider.categoryById(entry.key);
                  final catColor = AppColors.fromHex(cat.colorHex);
                  final share = cycleExp > 0
                      ? (entry.value / cycleExp).clamp(0.0, 1.0)
                      : 0.0;
                  return Container(
                    width: 152,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            CategoryIconWidget(
                              iconName: cat.iconName,
                              colorHex: cat.colorHex,
                              containerSize: 28,
                              size: 15,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cat.name,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          _maskOrFormat(entry.value, sym),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: share,
                            minHeight: 4,
                            backgroundColor: catColor.withValues(alpha: 0.14),
                            valueColor: AlwaysStoppedAnimation<Color>(catColor),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Recent Transactions',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton(
                onPressed: widget.onSeeAllTransactions,
                child: const Text('See All'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (recent.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      size: 40,
                      color: theme.colorScheme.primary.withValues(alpha: 0.75),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No transactions yet',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Log your first expense, income, or scan a receipt above.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    FilledButton.tonalIcon(
                      onPressed: () => AddEditTransactionDialog.show(context),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add First Transaction'),
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(recent.length, (i) {
              final tx = recent[i];
              final cat = provider.categoryById(tx.categoryId);
              final sub = provider.maybeCategoryById(tx.subcategoryId);
              return TransactionCard(
                transaction: tx,
                category: cat,
                subcategory: sub,
                currencySymbol: sym,
                onTap: () => AddEditTransactionDialog.show(
                  context,
                  existing: tx,
                ),
              ).animate().fadeIn(
                    delay: (35 * i).ms,
                    duration: 240.ms,
                  );
            }),
        ],
      ),
    );
  }

  Widget _buildDueRecurringBanner(
    BuildContext context,
    LedgerProvider provider,
    ThemeData theme,
    String sym,
  ) {
    final dueItems = provider.dueRecurringBills;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.autorenew_rounded,
                    color: AppColors.accent,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Recurring Due (${dueItems.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (dueItems.length > 1)
                  TextButton(
                    onPressed: () async {
                      final count = await provider.confirmAllDueRecurring();
                      if (context.mounted && count > 0) {
                        AppFeedback.showSuccess(
                          context,
                          'Logged $count recurring items',
                        );
                      }
                    },
                    child: const Text('Confirm All'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ...dueItems.take(3).map((item) {
              final t = item.template;
              final cat = provider.categoryById(t.categoryId);
              final dueDay = DateTime(
                item.dueDate.year,
                item.dueDate.month,
                item.dueDate.day,
              );
              final diffDays = dueDay.difference(today).inDays;
              final dueLabel = diffDays < 0
                  ? 'Overdue'
                  : diffDays == 0
                      ? 'Due Today'
                      : 'In ${diffDays}d';
              final dueColor = diffDays <= 0 ? AppColors.warning : AppColors.primary;

              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    CategoryIconWidget(
                      iconName: cat.iconName,
                      colorHex: cat.colorHex,
                      containerSize: 34,
                      size: 16,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Row(
                            children: [
                              Text(
                                dueLabel,
                                style: TextStyle(
                                  color: dueColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                ' • ${t.isIncome ? '+' : '-'}${_maskOrFormat(t.amount, sym)}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Skip this cycle',
                      icon: const Icon(Icons.close_rounded, size: 17),
                      onPressed: () =>
                          provider.skipRecurringOccurrence(item.skipKey),
                    ),
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () async {
                        await provider.confirmRecurringBill(item);
                        if (context.mounted) {
                          AppFeedback.showSuccess(
                            context,
                            'Logged "${t.title}"',
                          );
                        }
                      },
                      child: const Text('Log'),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 240.ms);
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _HeroMetric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white60, fontSize: 11.5),
              ),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BudgetNudgeBanner extends StatelessWidget {
  final String title;
  final String message;
  final bool isCritical;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _BudgetNudgeBanner({
    required this.title,
    required this.message,
    required this.isCritical,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final color = isCritical ? AppColors.danger : AppColors.warning;
    final theme = Theme.of(context);

    return Material(
      color: color.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.32)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(
                isCritical
                    ? Icons.warning_amber_rounded
                    : Icons.notifications_active_outlined,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 17),
                onPressed: onDismiss,
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 220.ms);
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Material(
        color: theme.cardTheme.color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: theme.colorScheme.outline),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
            child: Column(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
