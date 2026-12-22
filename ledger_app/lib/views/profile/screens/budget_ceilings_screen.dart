import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/ledger_provider.dart';
import '../../../widgets/category_icon_widget.dart';

class BudgetCeilingsScreen extends StatefulWidget {
  const BudgetCeilingsScreen({super.key});

  @override
  State<BudgetCeilingsScreen> createState() => _BudgetCeilingsScreenState();
}

class _BudgetCeilingsScreenState extends State<BudgetCeilingsScreen> {
  late TextEditingController _totalCtrl;
  final TextEditingController _searchCtrl = TextEditingController();
  late int _cycleDay;
  final Map<String, TextEditingController> _catCtrls = {};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<LedgerProvider>();
    final config = provider.budgetConfig;
    _totalCtrl = TextEditingController(
      text: config.totalBudget > 0 ? config.totalBudget.toStringAsFixed(0) : '',
    );
    _cycleDay = config.cycleStartDay;
    for (final cat in provider.topCategories(type: 'expense')) {
      final limit = config.categoryBudgets[cat.id];
      _catCtrls[cat.id] = TextEditingController(
        text: limit != null && limit > 0 ? limit.toStringAsFixed(0) : '',
      );
      for (final sub in provider.subcategoriesFor(cat.id)) {
        final subLimit = config.categoryBudgets[sub.id];
        _catCtrls[sub.id] = TextEditingController(
          text: subLimit != null && subLimit > 0
              ? subLimit.toStringAsFixed(0)
              : '',
        );
      }
    }
  }

  @override
  void dispose() {
    _totalCtrl.dispose();
    _searchCtrl.dispose();
    for (final c in _catCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  double get _totalLimit => double.tryParse(_totalCtrl.text.trim()) ?? 0.0;

  double _allocatedSum(LedgerProvider provider) {
    double sum = 0;
    for (final cat in provider.topCategories(type: 'expense')) {
      final ctrl = _catCtrls[cat.id];
      if (ctrl == null) continue;
      final v = double.tryParse(ctrl.text.trim()) ?? 0.0;
      if (v > 0) sum += v;
    }
    return sum;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final provider = context.read<LedgerProvider>();
    final total = _totalLimit;
    final Map<String, double> catMap = {};
    _catCtrls.forEach((id, ctrl) {
      final v = double.tryParse(ctrl.text.trim());
      if (v != null && v > 0) {
        catMap[id] = v;
      }
    });

    await provider.saveBudgetConfig(
      provider.budgetConfig.copyWith(
        totalBudget: total,
        categoryBudgets: catMap,
        cycleStartDay: _cycleDay,
      ),
    );
    if (mounted) {
      Navigator.pop(context);
      AppFeedback.showSuccess(context, 'Budget ceilings saved');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sym = provider.currencySymbol;
    final q = _searchCtrl.text.trim().toLowerCase();

    final expenseCats = provider.topCategories(type: 'expense').where((cat) {
      if (q.isEmpty) return true;
      if (cat.name.toLowerCase().contains(q)) return true;
      return provider
          .subcategoriesFor(cat.id)
          .any((s) => s.name.toLowerCase().contains(q));
    }).toList();

    final allocated = _allocatedSum(provider);
    final total = _totalLimit;
    final overAllocated = total > 0 && allocated > total;
    final allocRatio = total > 0 ? (allocated / total).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget Ceilings & Health'),
        actions: [
          if (allocated > 0)
            TextButton(
              onPressed: () {
                setState(() {
                  _totalCtrl.text = allocated.toStringAsFixed(0);
                });
              },
              child: const Text('Match Sum'),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outline),
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded, size: 20),
              label: Text(
                  _saving ? 'Saving...' : 'Save Budget Configuration'),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          // Live Allocation Health Card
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
                color: (overAllocated ? AppColors.warning : AppColors.primary)
                    .withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Budget Allocation Health',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (overAllocated
                                ? AppColors.warning
                                : AppColors.income)
                            .withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        total == 0
                            ? 'Set Ceiling'
                            : overAllocated
                                ? 'Over-allocated'
                                : 'Balanced',
                        style: TextStyle(
                          color: overAllocated
                              ? AppColors.warning
                              : AppColors.income,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Monthly Ceiling',
                              style: TextStyle(
                                  color: Colors.white60, fontSize: 11)),
                          Text(
                            AppFormatters.formatCurrency(total, symbol: sym),
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Category Sum',
                              style: TextStyle(
                                  color: Colors.white60, fontSize: 11)),
                          Text(
                            AppFormatters.formatCurrency(allocated,
                                symbol: sym),
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: overAllocated
                                  ? AppColors.warning
                                  : AppColors.primaryLight,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: allocRatio,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      overAllocated
                          ? AppColors.warning
                          : AppColors.primaryLight,
                    ),
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 240.ms),
          const SizedBox(height: 16),

          // Monthly Ceiling & Payday Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Monthly Budget Ceiling',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _totalCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    decoration: InputDecoration(
                      labelText: 'Monthly Limit',
                      prefixText: '$sym ',
                      suffixIcon: _totalCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _totalCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [15000, 25000, 50000, 75000, 100000].map((val) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(
                              AppFormatters.formatCompact(
                                val.toDouble(),
                                symbol: sym,
                              ),
                            ),
                            onPressed: () {
                              setState(() {
                                _totalCtrl.text = val.toString();
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Align monthly budget reset with your payday',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [1, 5, 15, 25].map((d) {
                      return ChoiceChip(
                        label: Text(d == 25 ? '25th (Payday)' : '${d}th'),
                        selected: _cycleDay == d,
                        onSelected: (_) => setState(() => _cycleDay = d),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: _cycleDay,
                    decoration: const InputDecoration(
                      labelText: 'Or pick any day (1–28)',
                      prefixIcon: Icon(Icons.event_repeat_rounded),
                    ),
                    items: List.generate(28, (i) => i + 1)
                        .map(
                          (d) => DropdownMenuItem(
                            value: d,
                            child: Text(
                              d == 1
                                  ? '1st of every month'
                                  : d == 25
                                      ? '25th (Payday)'
                                      : 'Day $d of every month',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _cycleDay = v);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Per-Category Ceilings',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${expenseCats.length} categories',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.textTheme.bodySmall?.color
                      ?.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Filter categories...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),

          ...expenseCats.map((cat) {
            final ctrl = _catCtrls[cat.id]!;
            final spentThisCycle = provider.spendForCategoryInCycle(cat.id);
            final hasLimit = (double.tryParse(ctrl.text.trim()) ?? 0) > 0;
            final subs = provider.subcategoriesFor(cat.id);
            final activeSubCapsCount = subs
                .where(
                  (s) =>
                      (double.tryParse(_catCtrls[s.id]?.text.trim() ?? '') ??
                          0) >
                      0,
                )
                .length;

            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: ValueKey('budget_${cat.id}_${q.isNotEmpty}'),
                  initiallyExpanded: q.isNotEmpty &&
                      subs.any((s) => s.name.toLowerCase().contains(q)),
                  tilePadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: CategoryIconWidget(
                    iconName: cat.iconName,
                    colorHex: cat.colorHex,
                    containerSize: 40,
                    size: 19,
                  ),
                  title: Text(
                    cat.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    activeSubCapsCount > 0
                        ? 'Spent: ${AppFormatters.formatCompact(spentThisCycle, symbol: sym)} • $activeSubCapsCount sub-caps'
                        : 'Spent: ${AppFormatters.formatCompact(spentThisCycle, symbol: sym)} this cycle',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: theme.textTheme.bodySmall?.color
                          ?.withValues(alpha: 0.65),
                    ),
                  ),
                  trailing: SizedBox(
                    width: 126,
                    child: TextField(
                      controller: ctrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                      decoration: InputDecoration(
                        hintText: 'Limit',
                        prefixText: '$sym ',
                        isDense: true,
                        suffixIcon: hasLimit
                            ? IconButton(
                                icon:
                                    const Icon(Icons.close_rounded, size: 16),
                                onPressed: () {
                                  ctrl.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  children: subs.map((sub) {
                    final subCtrl = _catCtrls[sub.id];
                    if (subCtrl == null) return const SizedBox.shrink();
                    final subSpent = provider.spendForCategoryInCycle(sub.id);
                    final hasSubLimit =
                        (double.tryParse(subCtrl.text.trim()) ?? 0) > 0;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(26, 4, 14, 8),
                      child: Row(
                        children: [
                          CategoryIconWidget(
                            iconName: sub.iconName,
                            colorHex: sub.colorHex,
                            containerSize: 30,
                            size: 14,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sub.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  'Spent: ${AppFormatters.formatCompact(subSpent, symbol: sym)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.textTheme.bodySmall?.color
                                        ?.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 120,
                            child: TextField(
                              controller: subCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                              decoration: InputDecoration(
                                hintText: 'Sub-cap',
                                prefixText: '$sym ',
                                isDense: true,
                                suffixIcon: hasSubLimit
                                    ? IconButton(
                                        icon: const Icon(Icons.close_rounded,
                                            size: 15),
                                        onPressed: () {
                                          subCtrl.clear();
                                          setState(() {});
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
