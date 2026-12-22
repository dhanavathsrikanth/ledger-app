import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/payment_methods.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/transaction_model.dart';
import '../../../providers/ledger_provider.dart';
import '../../../widgets/category_icon_widget.dart';
import '../../../widgets/transaction_card.dart';
import '../../transactions/add_edit_transaction_dialog.dart';

class LedgerTab extends StatefulWidget {
  const LedgerTab({super.key});

  @override
  State<LedgerTab> createState() => _LedgerTabState();
}

class _LedgerTabState extends State<LedgerTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _typeFilter = 'all'; // 'all' | 'expense' | 'income' | 'recurring'
  String _dateRangeFilter = 'all'; // 'all' | 'today' | '7d' | 'cycle' | 'month'
  String? _categoryFilter;
  String? _paymentFilter;
  String _sortBy = 'newest'; // 'newest' | 'highest' | 'lowest'

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  int get _activeFilterCount {
    int count = 0;
    if (_typeFilter != 'all') count++;
    if (_dateRangeFilter != 'all') count++;
    if (_categoryFilter != null) count++;
    if (_paymentFilter != null) count++;
    if (_searchCtrl.text.trim().isNotEmpty) count++;
    return count;
  }

  bool get _hasActiveFilters => _activeFilterCount > 0;

  void _resetFilters() {
    _searchCtrl.clear();
    setState(() {
      _typeFilter = 'all';
      _dateRangeFilter = 'all';
      _categoryFilter = null;
      _paymentFilter = null;
    });
  }

  bool _matchesDateRange(DateTime date, LedgerProvider provider) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final txDay = DateTime(date.year, date.month, date.day);

    switch (_dateRangeFilter) {
      case 'today':
        return txDay == today;
      case '7d':
        return !txDay.isBefore(today.subtract(const Duration(days: 6)));
      case 'cycle':
        final start = provider.currentCycleStart;
        final end = provider.currentCycleEnd.add(const Duration(days: 1));
        return !date.isBefore(start) && date.isBefore(end);
      case 'month':
        return date.year == now.year && date.month == now.month;
      default:
        return true;
    }
  }

  String _dateRangeLabel(String key) {
    switch (key) {
      case 'today':
        return 'Today';
      case '7d':
        return 'Last 7 Days';
      case 'cycle':
        return 'This Cycle';
      case 'month':
        return 'This Month';
      default:
        return 'All Time';
    }
  }

  Future<void> _openFilterSheet(LedgerProvider provider) async {
    String tempType = _typeFilter;
    String tempRange = _dateRangeFilter;
    String? tempCat = _categoryFilter;
    String? tempPay = _paymentFilter;
    final topCats = provider.topCategories();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final theme = Theme.of(ctx);
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filter Ledger',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            tempType = 'all';
                            tempRange = 'all';
                            tempCat = null;
                            tempPay = null;
                          });
                        },
                        child: const Text('Clear All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('Timeframe',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['all', 'today', '7d', 'cycle', 'month']
                        .map(
                          (r) => ChoiceChip(
                            label: Text(_dateRangeLabel(r)),
                            selected: tempRange == r,
                            onSelected: (_) =>
                                setSheetState(() => tempRange = r),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('Payment Method',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All Methods'),
                        selected: tempPay == null,
                        onSelected: (_) => setSheetState(() => tempPay = null),
                      ),
                      ...PaymentMethods.all.map(
                        (m) => ChoiceChip(
                          avatar: PaymentMethodIcon(method: m, size: 14),
                          label: Text(m),
                          selected: tempPay == m,
                          onSelected: (v) =>
                              setSheetState(() => tempPay = v ? m : null),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Category',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All Categories'),
                        selected: tempCat == null,
                        onSelected: (_) => setSheetState(() => tempCat = null),
                      ),
                      ...topCats.map(
                        (c) => ChoiceChip(
                          avatar: Icon(
                            CategoryIconWidget.resolve(c.iconName),
                            size: 14,
                            color: AppColors.fromHex(c.colorHex),
                          ),
                          label: Text(c.name),
                          selected: tempCat == c.id,
                          onSelected: (v) =>
                              setSheetState(() => tempCat = v ? c.id : null),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _typeFilter = tempType;
                          _dateRangeFilter = tempRange;
                          _categoryFilter = tempCat;
                          _paymentFilter = tempPay;
                        });
                        Navigator.pop(ctx);
                      },
                      child: const Text('Apply Filters'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final sym = provider.currencySymbol;
    final q = _searchCtrl.text.trim().toLowerCase();

    final filtered = provider.transactions.where((tx) {
      if (_typeFilter == 'expense' && !tx.isExpense) return false;
      if (_typeFilter == 'income' && !tx.isIncome) return false;
      if (_typeFilter == 'recurring' && !tx.isRecurring) return false;
      if (!_matchesDateRange(tx.date, provider)) return false;
      if (_categoryFilter != null && tx.categoryId != _categoryFilter) {
        return false;
      }
      if (_paymentFilter != null && tx.paymentMethod != _paymentFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        final catName = provider.categoryById(tx.categoryId).name.toLowerCase();
        final subName =
            provider.maybeCategoryById(tx.subcategoryId)?.name.toLowerCase() ??
                '';
        final matches = tx.title.toLowerCase().contains(q) ||
            (tx.note?.toLowerCase().contains(q) ?? false) ||
            tx.paymentMethod.toLowerCase().contains(q) ||
            catName.contains(q) ||
            subName.contains(q);
        if (!matches) return false;
      }
      return true;
    }).toList();

    if (_sortBy == 'highest') {
      filtered.sort((a, b) => b.amount.compareTo(a.amount));
    } else if (_sortBy == 'lowest') {
      filtered.sort((a, b) => a.amount.compareTo(b.amount));
    } else {
      filtered.sort((a, b) => b.date.compareTo(a.date));
    }

    double filteredIn = 0;
    double filteredOut = 0;
    for (final t in filtered) {
      if (t.isIncome) {
        filteredIn += t.amount;
      } else {
        filteredOut += t.amount;
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row with Filter Sheet & Sort
              Row(
                children: [
                  Text(
                    'Ledger',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${filtered.length}',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (_hasActiveFilters)
                    TextButton(
                      onPressed: _resetFilters,
                      child: const Text('Reset'),
                    ),
                  Badge(
                    isLabelVisible: _activeFilterCount > 0,
                    label: Text('$_activeFilterCount'),
                    child: IconButton.filledTonal(
                      onPressed: () => _openFilterSheet(provider),
                      icon: const Icon(Icons.filter_list_rounded, size: 20),
                      tooltip: 'Filter by date, category & payment',
                    ),
                  ),
                  const SizedBox(width: 4),
                  PopupMenuButton<String>(
                    initialValue: _sortBy,
                    icon: const Icon(Icons.sort_rounded, size: 20),
                    tooltip: 'Sort transactions',
                    onSelected: (v) => setState(() => _sortBy = v),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                          value: 'newest', child: Text('Newest First')),
                      PopupMenuItem(
                          value: 'highest', child: Text('Highest Amount')),
                      PopupMenuItem(
                          value: 'lowest', child: Text('Lowest Amount')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Search Field
              TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search title, category, UPI, note...',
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
              const SizedBox(height: 10),

              // Segmented Type Switcher
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('All')),
                    ButtonSegment(value: 'expense', label: Text('Expense')),
                    ButtonSegment(value: 'income', label: Text('Income')),
                    ButtonSegment(value: 'recurring', label: Text('Recurring')),
                  ],
                  selected: {_typeFilter},
                  onSelectionChanged: (s) =>
                      setState(() => _typeFilter = s.first),
                ),
              ),
              const SizedBox(height: 8),

              // Compact Quick Filter Strip: Timeframe + Payment Methods
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ...['all', 'today', '7d', 'cycle', 'month'].map((r) {
                      final selected = _dateRangeFilter == r;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(_dateRangeLabel(r)),
                          selected: selected,
                          onSelected: (_) =>
                              setState(() => _dateRangeFilter = r),
                        ),
                      );
                    }),
                    ...PaymentMethods.all.map((m) {
                      final selected = _paymentFilter == m;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          avatar: PaymentMethodIcon(method: m, size: 13),
                          label: Text(m),
                          selected: selected,
                          onSelected: (v) =>
                              setState(() => _paymentFilter = v ? m : null),
                        ),
                      );
                    }),
                  ],
                ),
              ),

              // Live Filtered Totals Bar
              if (filtered.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: theme.cardTheme.color,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                  child: Row(
                    children: [
                      _SummaryStat(
                        label: 'In',
                        value: AppFormatters.formatCompact(filteredIn,
                            symbol: sym),
                        color: AppColors.income,
                      ),
                      const SizedBox(width: 14),
                      _SummaryStat(
                        label: 'Out',
                        value: AppFormatters.formatCompact(filteredOut,
                            symbol: sym),
                        color: AppColors.expense,
                      ),
                      const Spacer(),
                      _SummaryStat(
                        label: 'Net',
                        value: AppFormatters.formatCompact(
                            filteredIn - filteredOut,
                            symbol: sym),
                        color: (filteredIn - filteredOut) >= 0
                            ? AppColors.income
                            : AppColors.expense,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Transaction List
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 42,
                          color:
                              theme.colorScheme.primary.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No matching transactions',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _hasActiveFilters
                              ? 'Try clearing your search or filters.'
                              : 'Tap + below to record your first entry.',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (_hasActiveFilters) ...[
                          const SizedBox(height: 12),
                          FilledButton.tonal(
                            onPressed: _resetFilters,
                            child: const Text('Clear Filters'),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 108),
                  itemCount: filtered.length,
                  itemBuilder: (context, idx) {
                    final tx = filtered[idx];
                    final cat = provider.categoryById(tx.categoryId);
                    final sub = provider.maybeCategoryById(tx.subcategoryId);

                    final showDateHeader = _sortBy == 'newest' &&
                        (idx == 0 ||
                            !_isSameDay(filtered[idx - 1].date, tx.date));

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showDateHeader)
                          _DateGroupHeader(
                            date: tx.date,
                            dayTransactions: filtered
                                .where((t) => _isSameDay(t.date, tx.date))
                                .toList(),
                            currencySymbol: sym,
                          ),
                        Dismissible(
                          key: ValueKey(tx.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: AppColors.danger.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.danger,
                            ),
                          ),
                          onDismissed: (_) {
                            provider.deleteTransaction(tx.id);
                            AppFeedback.showInfo(
                                context, 'Deleted "${tx.title}"');
                          },
                          child: TransactionCard(
                            transaction: tx,
                            category: cat,
                            subcategory: sub,
                            currencySymbol: sym,
                            showDate: _sortBy != 'newest',
                            onTap: () => AddEditTransactionDialog.show(
                              context,
                              existing: tx,
                            ),
                          ),
                        ).animate().fadeIn(
                              delay: (idx < 10 ? 25 * idx : 0).ms,
                              duration: 200.ms,
                            ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DateGroupHeader extends StatelessWidget {
  final DateTime date;
  final List<TransactionModel> dayTransactions;
  final String currencySymbol;

  const _DateGroupHeader({
    required this.date,
    required this.dayTransactions,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    double net = 0;
    for (final t in dayTransactions) {
      net += t.isIncome ? t.amount : -t.amount;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            AppFormatters.formatRelativeDate(date),
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color:
                  theme.textTheme.bodySmall?.color?.withValues(alpha: 0.72),
            ),
          ),
          Text(
            '${net >= 0 ? '+' : ''}${AppFormatters.formatCurrency(net, symbol: currencySymbol)}',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: net >= 0 ? AppColors.income : AppColors.expense,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.color
                    ?.withValues(alpha: 0.65),
              ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 13,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
