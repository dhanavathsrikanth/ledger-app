import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/payment_methods.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/transaction_model.dart';
import '../../../providers/ledger_provider.dart';
import '../../../widgets/category_icon_widget.dart';
import '../../../widgets/kpi_card.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  int _monthsWindow = 6; // 1, 3, 6, 12, 0 (All)
  String _breakdownType = 'expense'; // 'expense' | 'income'

  List<TransactionModel> _scopedTransactions(LedgerProvider provider) {
    if (_monthsWindow == 0) return provider.transactions;
    final now = DateTime.now();
    final cutoff = DateTime(now.year, now.month - _monthsWindow + 1, 1);
    return provider.transactions
        .where((t) => !t.date.isBefore(cutoff))
        .toList();
  }

  String _windowTitle() {
    switch (_monthsWindow) {
      case 1:
        return '1 Month';
      case 3:
        return '3 Months';
      case 6:
        return '6 Months';
      case 12:
        return '12 Months';
      default:
        return 'All Time';
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sym = provider.currencySymbol;

    final scoped = _scopedTransactions(provider);
    final chartMonths = _monthsWindow == 0 ? 12 : (_monthsWindow == 1 ? 3 : _monthsWindow);
    final series = provider.monthlyCashflowSeries(chartMonths);

    double totalIn = 0;
    double totalOut = 0;
    final Map<String, double> catTotals = {};
    final Map<String, double> subTotals = {};
    final Map<String, double> paymentTotals = {};

    for (final tx in scoped) {
      if (tx.isIncome) {
        totalIn += tx.amount;
      } else {
        totalOut += tx.amount;
        paymentTotals[tx.paymentMethod] =
            (paymentTotals[tx.paymentMethod] ?? 0) + tx.amount;
      }
      if (tx.type == _breakdownType) {
        if (tx.isSplit) {
          for (final s in tx.splits) {
            final cat = provider.categoryById(s.categoryId);
            final rootId = cat.isSubcategory ? (cat.parentId ?? cat.id) : cat.id;
            catTotals[rootId] = (catTotals[rootId] ?? 0) + s.amount;
            if (s.subcategoryId != null && s.subcategoryId!.isNotEmpty) {
              subTotals[s.subcategoryId!] =
                  (subTotals[s.subcategoryId!] ?? 0) + s.amount;
            }
          }
        } else {
          final cat = provider.categoryById(tx.categoryId);
          final rootId = cat.isSubcategory ? (cat.parentId ?? cat.id) : cat.id;
          catTotals[rootId] = (catTotals[rootId] ?? 0) + tx.amount;

          if (tx.subcategoryId != null && tx.subcategoryId!.isNotEmpty) {
            subTotals[tx.subcategoryId!] =
                (subTotals[tx.subcategoryId!] ?? 0) + tx.amount;
          }
        }
      }
    }

    final sortedCats = catTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final sortedSubs = subTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final sortedPayments = paymentTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final largestExpenses = scoped.where((t) => t.isExpense).toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final netCashflow = totalIn - totalOut;
    final savingsPct =
        totalIn > 0 ? ((totalIn - totalOut) / totalIn * 100).clamp(-100, 100) : 0.0;
    final daysSpan = _monthsWindow == 0 ? 365 : (_monthsWindow * 30);
    final avgDailySpend = totalOut / daysSpan;
    final ratioText = totalOut > 0
        ? '${(totalIn / totalOut).toStringAsFixed(2)}x'
        : (totalIn > 0 ? '∞' : '—');
    final breakdownTotal =
        sortedCats.fold<double>(0.0, (sum, e) => sum + e.value);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 108),
      children: [
        // Header
        Text(
          'Reports & Analytics',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        Text(
          'Deep cashflow, category, subcategory & payment intelligence',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 14),

        // Timeframe Selector
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 1, label: Text('1M')),
              ButtonSegment(value: 3, label: Text('3M')),
              ButtonSegment(value: 6, label: Text('6M')),
              ButtonSegment(value: 12, label: Text('1Y')),
              ButtonSegment(value: 0, label: Text('All')),
            ],
            selected: {_monthsWindow},
            onSelectionChanged: (s) =>
                setState(() => _monthsWindow = s.first),
          ),
        ),
        const SizedBox(height: 16),

        // Net Cashflow Summary Banner
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xFF1A2538), Color(0xFF121722)]
                  : const [Color(0xFF1E3A8A), Color(0xFF1E293B)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Net Cashflow (${_windowTitle()})',
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: (savingsPct >= 0
                              ? AppColors.income
                              : AppColors.expense)
                          .withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Savings ${savingsPct.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: savingsPct >= 0
                            ? AppColors.income
                            : const Color(0xFFFDA4AF),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${netCashflow >= 0 ? '+' : ''}${AppFormatters.formatCurrency(netCashflow, symbol: sym)}',
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _BannerStat(
                      label: 'Total Inflows',
                      value: AppFormatters.formatCurrency(totalIn, symbol: sym),
                      color: AppColors.income,
                    ),
                  ),
                  Expanded(
                    child: _BannerStat(
                      label: 'Total Outflows',
                      value: AppFormatters.formatCurrency(totalOut, symbol: sym),
                      color: const Color(0xFFFDA4AF),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ).animate().fadeIn(duration: 240.ms),
        const SizedBox(height: 14),

        // Deep KPI Grid
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Avg Daily Spend',
                value: AppFormatters.formatCompact(avgDailySpend, symbol: sym),
                icon: Icons.today_rounded,
                color: AppColors.accent,
                subtitle: 'Over $_windowTitle',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                label: 'Inflow / Outflow',
                value: ratioText,
                icon: Icons.balance_rounded,
                color: AppColors.secondary,
                subtitle: totalIn >= totalOut ? 'Healthy surplus' : 'Overspending',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: KpiCard(
                label: 'Weekly Velocity',
                value: AppFormatters.formatCompact(
                  provider.weeklyCashflowVelocity,
                  symbol: sym,
                ),
                icon: Icons.speed_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: KpiCard(
                label: 'Annual Velocity',
                value: AppFormatters.formatCompact(
                  provider.annualCashflowVelocity,
                  symbol: sym,
                ),
                icon: Icons.auto_graph_rounded,
                color: AppColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Inflows vs Outflows Bar Chart
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Inflows vs Outflows (${_windowTitle()})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      children: [
                        _LegendDot(color: AppColors.income, label: 'In'),
                        const SizedBox(width: 10),
                        _LegendDot(color: AppColors.expense, label: 'Out'),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: BarChart(
                    BarChartData(
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: theme.colorScheme.outline.withValues(alpha: 0.4),
                          strokeWidth: 0.8,
                        ),
                      ),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, _, rod, rodIndex) {
                            final label = rodIndex == 0 ? 'Inflow' : 'Outflow';
                            return BarTooltipItem(
                              '$label\n${AppFormatters.formatCompact(rod.toY, symbol: sym)}',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) {
                              final i = val.toInt();
                              if (i < 0 || i >= series.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  DateFormat('MMM').format(series[i].month),
                                  style: theme.textTheme.labelSmall,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(series.length, (i) {
                        final item = series[i];
                        return BarChartGroupData(
                          x: i,
                          barsSpace: 4,
                          barRods: [
                            BarChartRodData(
                              toY: item.income,
                              color: AppColors.income,
                              width: chartMonths > 6 ? 7 : 11,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            BarChartRodData(
                              toY: item.expense,
                              color: AppColors.expense,
                              width: chartMonths > 6 ? 7 : 11,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Net Savings Trend Line Chart
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Net Savings Trend',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 160,
                  child: LineChart(
                    LineChartData(
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: theme.colorScheme.outline.withValues(alpha: 0.4),
                          strokeWidth: 0.8,
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) {
                              final i = val.toInt();
                              if (i < 0 || i >= series.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  DateFormat('MMM').format(series[i].month),
                                  style: theme.textTheme.labelSmall,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          isCurved: true,
                          color: AppColors.primary,
                          barWidth: 3,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: AppColors.primary.withValues(alpha: 0.14),
                          ),
                          spots: List.generate(
                            series.length,
                            (i) => FlSpot(
                              i.toDouble(),
                              series[i].income - series[i].expense,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Category Breakdown (Toggle Expense / Income)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Category Breakdown',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 'expense', label: Text('Expense')),
                        ButtonSegment(value: 'income', label: Text('Income')),
                      ],
                      selected: {_breakdownType},
                      onSelectionChanged: (s) =>
                          setState(() => _breakdownType = s.first),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (sortedCats.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('No data in this timeframe.')),
                  )
                else ...[
                  SizedBox(
                    height: 185,
                    child: PieChart(
                      PieChartData(
                        centerSpaceRadius: 48,
                        sectionsSpace: 2,
                        sections: sortedCats.take(7).map((entry) {
                          final cat = provider.categoryById(entry.key);
                          final color = AppColors.fromHex(cat.colorHex);
                          final pct = breakdownTotal > 0
                              ? (entry.value / breakdownTotal * 100)
                              : 0.0;
                          return PieChartSectionData(
                            value: entry.value,
                            color: color,
                            radius: 42,
                            title: pct >= 8 ? '${pct.toStringAsFixed(0)}%' : '',
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...sortedCats.map((entry) {
                    final cat = provider.categoryById(entry.key);
                    final color = AppColors.fromHex(cat.colorHex);
                    final share = breakdownTotal > 0
                        ? (entry.value / breakdownTotal).clamp(0.0, 1.0)
                        : 0.0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CategoryIconWidget(
                                iconName: cat.iconName,
                                colorHex: cat.colorHex,
                                containerSize: 28,
                                size: 15,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  cat.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                              Text(
                                '${(share * 100).toStringAsFixed(1)}%',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                AppFormatters.formatCurrency(entry.value,
                                    symbol: sym),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: share,
                              minHeight: 5,
                              backgroundColor: color.withValues(alpha: 0.14),
                              valueColor: AlwaysStoppedAnimation<Color>(color),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),

        // Top Subcategories Drilldown
        if (sortedSubs.isNotEmpty) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Top Subcategories',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...sortedSubs.take(6).map((entry) {
                    final sub = provider.categoryById(entry.key);
                    final parent = sub.parentId != null
                        ? provider.maybeCategoryById(sub.parentId)
                        : null;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          CategoryIconWidget(
                            iconName: sub.iconName,
                            colorHex: sub.colorHex,
                            containerSize: 32,
                            size: 16,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sub.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                                if (parent != null)
                                  Text(
                                    parent.name,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.textTheme.bodySmall?.color
                                          ?.withValues(alpha: 0.6),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            AppFormatters.formatCurrency(entry.value,
                                symbol: sym),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],

        // Payment Method Split
        if (sortedPayments.isNotEmpty) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Spending by Payment Method',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...sortedPayments.map((entry) {
                    final share = totalOut > 0
                        ? (entry.value / totalOut).clamp(0.0, 1.0)
                        : 0.0;
                    final color = PaymentMethods.color(entry.key);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              PaymentMethodIcon(method: entry.key, size: 15),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  entry.key,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                              Text(
                                '${(share * 100).toStringAsFixed(1)}%',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                AppFormatters.formatCurrency(entry.value,
                                    symbol: sym),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: share,
                              minHeight: 5,
                              backgroundColor: color.withValues(alpha: 0.14),
                              valueColor: AlwaysStoppedAnimation<Color>(color),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],

        // Top 5 Largest Expenses
        if (largestExpenses.isNotEmpty) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Top Largest Expenses',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...largestExpenses.take(5).map((tx) {
                    final cat = provider.categoryById(tx.categoryId);
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: CategoryIconWidget(
                        iconName: cat.iconName,
                        colorHex: cat.colorHex,
                        containerSize: 34,
                        size: 16,
                      ),
                      title: Text(
                        tx.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${AppFormatters.formatRelativeDate(tx.date)} • ${tx.paymentMethod}',
                      ),
                      trailing: Text(
                        AppFormatters.formatCurrency(tx.amount, symbol: sym),
                        style: const TextStyle(
                          color: AppColors.expense,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _BannerStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _BannerStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11.5)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
