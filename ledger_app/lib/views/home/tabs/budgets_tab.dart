import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/ledger_provider.dart';
import '../../../widgets/budget_progress_card.dart';
import '../../../widgets/category_icon_widget.dart';
import '../../../widgets/kpi_card.dart';
import '../../profile/screens/budget_ceilings_screen.dart';

class BudgetsTab extends StatefulWidget {
  const BudgetsTab({super.key});

  @override
  State<BudgetsTab> createState() => _BudgetsTabState();
}

class _BudgetsTabState extends State<BudgetsTab> {
  String _healthFilter = 'all'; // 'all' | 'risk' | 'healthy'

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sym = provider.currencySymbol;
    final config = provider.budgetConfig;
    final totalBudget = config.totalBudget;
    final spent = provider.cycleExpense;
    final ratio = totalBudget > 0 ? (spent / totalBudget).clamp(0.0, 1.0) : 0.0;
    final pct = totalBudget > 0 ? (spent / totalBudget * 100) : 0.0;
    final isOver = totalBudget > 0 && spent > totalBudget;
    final isWarning = !isOver && ratio >= 0.8;
    final remaining = totalBudget - spent;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysRemaining =
        provider.currentCycleEnd.difference(today).inDays.clamp(1, 31);
    final dailySafe = remaining > 0 ? remaining / daysRemaining : 0.0;

    final cycleLabel =
        '${DateFormat('MMM d').format(provider.currentCycleStart)} – ${DateFormat('MMM d').format(provider.currentCycleEnd)}';

    final statusColor = isOver
        ? AppColors.danger
        : isWarning
            ? AppColors.warning
            : AppColors.income;

    final allBudgetsSorted = config.categoryBudgets.entries.toList()
      ..sort((a, b) {
        final aRatio = a.value > 0
            ? provider.spendForCategoryInCycle(a.key) / a.value
            : 0.0;
        final bRatio = b.value > 0
            ? provider.spendForCategoryInCycle(b.key) / b.value
            : 0.0;
        return bRatio.compareTo(aRatio);
      });

    final allCatBudgets = allBudgetsSorted
        .where((e) => !provider.categoryById(e.key).isSubcategory)
        .toList();
    final subCatBudgets = allBudgetsSorted
        .where((e) => provider.categoryById(e.key).isSubcategory)
        .toList();

    final filteredCatBudgets = allCatBudgets.where((e) {
      final catSpent = provider.spendForCategoryInCycle(e.key);
      final r = e.value > 0 ? catSpent / e.value : 0.0;
      if (_healthFilter == 'risk') return r >= 0.8;
      if (_healthFilter == 'healthy') return r < 0.8;
      return true;
    }).toList();

    // Unbudgeted categories that already have spending this cycle
    final unbudgetedSpend = provider
        .categorySpendBreakdown(cycleOnly: true)
        .entries
        .where((e) => !config.categoryBudgets.containsKey(e.key))
        .take(4)
        .toList();

    void openAdjust() => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const BudgetCeilingsScreen()),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
      children: [
        // Header
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Budgets',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        cycleLabel,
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
                          color: AppColors.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${daysRemaining}d left',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: openAdjust,
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Adjust Limits'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Radial Budget Health Hero Card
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
              color: (isOver ? AppColors.danger : AppColors.primary)
                  .withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total Monthly Budget Ceiling',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white70,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      totalBudget > 0
                          ? (isOver
                              ? 'Exceeded'
                              : isWarning
                                  ? 'Near Limit'
                                  : 'On Track')
                          : 'Not Set',
                      style: TextStyle(
                        color: isOver ? const Color(0xFFFDA4AF) : statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  // Circular Gauge
                  SizedBox(
                    width: 102,
                    height: 102,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            startDegreeOffset: -90,
                            sectionsSpace: 0,
                            centerSpaceRadius: 36,
                            sections: [
                              PieChartSectionData(
                                value: totalBudget > 0 ? ratio * 100 : 0,
                                color: isOver
                                    ? AppColors.expense
                                    : AppColors.primaryLight,
                                radius: 11,
                                showTitle: false,
                              ),
                              PieChartSectionData(
                                value: totalBudget > 0
                                    ? (1 - ratio) * 100
                                    : 100,
                                color: Colors.white.withValues(alpha: 0.12),
                                radius: 11,
                                showTitle: false,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              totalBudget > 0
                                  ? '${pct.clamp(0, 999).toStringAsFixed(0)}%'
                                  : '—',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const Text(
                              'used',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Spent This Cycle',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11.5,
                          ),
                        ),
                        Text(
                          AppFormatters.formatCurrency(spent, symbol: sym),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          totalBudget > 0
                              ? (isOver
                                  ? 'Over by ${AppFormatters.formatCurrency(remaining.abs(), symbol: sym)}'
                                  : '${AppFormatters.formatCurrency(remaining, symbol: sym)} left of ${AppFormatters.formatCompact(totalBudget, symbol: sym)}')
                              : 'Tap "Adjust Limits" to set a monthly ceiling',
                          style: TextStyle(
                            color: isOver
                                ? const Color(0xFFFDA4AF)
                                : Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ).animate().fadeIn(duration: 260.ms).slideY(begin: 0.04, end: 0),
        const SizedBox(height: 14),

        // KPI Row
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Daily Safe-to-Spend',
                value: totalBudget > 0
                    ? AppFormatters.formatCompact(dailySafe, symbol: sym)
                    : '—',
                icon: Icons.today_rounded,
                color: AppColors.income,
                subtitle: totalBudget > 0
                    ? 'Next $daysRemaining days'
                    : 'Set ceiling first',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KpiCard(
                label: 'Reset Day',
                value: 'Day ${config.cycleStartDay}',
                icon: Icons.event_repeat_rounded,
                color: AppColors.secondary,
                subtitle: '${allCatBudgets.length} category limits',
              ),
            ),
          ],
        ),

        // Unbudgeted High-Spend Suggestions
        if (unbudgetedSpend.isNotEmpty) ...[
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Unbudgeted Spending',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton(
                onPressed: openAdjust,
                child: const Text('+ Set Limits'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: unbudgetedSpend.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, idx) {
                final entry = unbudgetedSpend[idx];
                final cat = provider.categoryById(entry.key);
                return GestureDetector(
                  onTap: openAdjust,
                  child: Container(
                    width: 150,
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
                              containerSize: 26,
                              size: 14,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                cat.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppFormatters.formatCompact(entry.value,
                                  symbol: sym),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.add_circle_outline_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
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
              'Category Spending Ceilings',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        if (allCatBudgets.isNotEmpty) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'all', label: Text('All')),
                ButtonSegment(value: 'risk', label: Text('At Risk (80%+)')),
                ButtonSegment(value: 'healthy', label: Text('On Track')),
              ],
              selected: {_healthFilter},
              onSelectionChanged: (s) =>
                  setState(() => _healthFilter = s.first),
            ),
          ),
        ],
        const SizedBox(height: 12),

        if (allCatBudgets.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(
                    Icons.pie_chart_outline_rounded,
                    size: 40,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'No category budgets configured yet. Tap "Adjust Limits" to set them.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.textTheme.bodyMedium?.color
                          ?.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.tonalIcon(
                    onPressed: openAdjust,
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Configure Limits'),
                  ),
                ],
              ),
            ),
          )
        else if (filteredCatBudgets.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'No categories match this filter.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          )
        else
          ...List.generate(filteredCatBudgets.length, (idx) {
            final entry = filteredCatBudgets[idx];
            final cat = provider.categoryById(entry.key);
            final catSpent = provider.spendForCategoryInCycle(entry.key);
            return BudgetProgressCard(
              category: cat,
              spent: catSpent,
              limit: entry.value,
              currencySymbol: sym,
              onTap: openAdjust,
            ).animate().fadeIn(delay: (35 * idx).ms, duration: 220.ms);
          }),

        if (subCatBudgets.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'Subcategory Caps',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(subCatBudgets.length, (idx) {
            final entry = subCatBudgets[idx];
            final sub = provider.categoryById(entry.key);
            final subSpent = provider.spendForCategoryInCycle(entry.key);
            return BudgetProgressCard(
              category: sub,
              spent: subSpent,
              limit: entry.value,
              currencySymbol: sym,
              onTap: openAdjust,
            ).animate().fadeIn(delay: (35 * idx).ms, duration: 220.ms);
          }),
        ],
      ],
    );
  }
}
