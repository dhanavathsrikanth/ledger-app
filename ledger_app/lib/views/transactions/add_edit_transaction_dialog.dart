import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/payment_methods.dart';
import '../../core/utils/app_feedback.dart';
import '../../core/utils/formatters.dart';
import '../../models/category_model.dart';
import '../../models/transaction_model.dart';
import '../../providers/ledger_provider.dart';
import '../../services/receipt_scanner_service.dart';
import '../../widgets/category_icon_widget.dart';

class _SplitRowState {
  String categoryId;
  String? subcategoryId;
  final TextEditingController amountCtrl;

  _SplitRowState({
    required this.categoryId,
    this.subcategoryId,
    String initialAmount = '',
  }) : amountCtrl = TextEditingController(text: initialAmount);

  double get amount => double.tryParse(amountCtrl.text.trim()) ?? 0.0;

  void dispose() => amountCtrl.dispose();
}

class AddEditTransactionDialog extends StatefulWidget {
  final TransactionModel? existing;
  final ParsedReceipt? parsedReceipt;
  final String? initialType;

  const AddEditTransactionDialog({
    super.key,
    this.existing,
    this.parsedReceipt,
    this.initialType,
  });

  static Future<void> show(
    BuildContext context, {
    TransactionModel? existing,
    ParsedReceipt? parsedReceipt,
    String? initialType,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AddEditTransactionDialog(
        existing: existing,
        parsedReceipt: parsedReceipt,
        initialType: initialType,
      ),
    );
  }

  @override
  State<AddEditTransactionDialog> createState() =>
      _AddEditTransactionDialogState();
}

class _AddEditTransactionDialogState extends State<AddEditTransactionDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _noteCtrl;

  late String _type;
  late String _categoryId;
  String? _subcategoryId;
  late String _paymentMethod;
  late DateTime _dateTime;
  late bool _isRecurring;
  late String _recurringFreq;
  bool _isSplitMode = false;
  final List<_SplitRowState> _splits = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<LedgerProvider>();
    final ex = widget.existing;
    final rec = widget.parsedReceipt;

    _type = ex?.type ?? widget.initialType ?? 'expense';
    _titleCtrl = TextEditingController(text: ex?.title ?? rec?.title ?? '');
    _amountCtrl = TextEditingController(
      text: ex != null
          ? ex.amount.toStringAsFixed(ex.amount % 1 == 0 ? 0 : 2)
          : (rec?.amount != null ? rec!.amount!.toStringAsFixed(2) : ''),
    );
    _noteCtrl = TextEditingController(text: ex?.note ?? '');

    final topCats = provider.topCategories(type: _type);
    final defaultCatId = topCats.isNotEmpty ? topCats.first.id : 'food';

    if (ex != null) {
      final cat = provider.categoryById(ex.categoryId);
      if (cat.isSubcategory && cat.parentId != null) {
        _categoryId = cat.parentId!;
        _subcategoryId = cat.id;
      } else {
        _categoryId = ex.categoryId;
        _subcategoryId = ex.subcategoryId;
      }
      if (ex.isSplit) {
        _isSplitMode = true;
        for (final s in ex.splits) {
          _splits.add(
            _SplitRowState(
              categoryId: s.categoryId,
              subcategoryId: s.subcategoryId,
              initialAmount:
                  s.amount.toStringAsFixed(s.amount % 1 == 0 ? 0 : 2),
            ),
          );
        }
      }
    } else if (rec?.suggestedCategoryId != null) {
      _categoryId = rec!.suggestedCategoryId!;
      _subcategoryId = rec.suggestedSubcategoryId;
    } else {
      _categoryId = defaultCatId;
      _subcategoryId = null;
    }

    _paymentMethod = ex?.paymentMethod ?? rec?.paymentMethod ?? 'UPI';
    if (!PaymentMethods.all.contains(_paymentMethod)) {
      _paymentMethod = 'UPI';
    }
    _dateTime = ex?.date ?? rec?.date ?? DateTime.now();
    _isRecurring = ex?.isRecurring ?? false;
    _recurringFreq = ex?.recurringFrequency ?? 'monthly';
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    for (final s in _splits) {
      s.dispose();
    }
    super.dispose();
  }

  void _switchType(String newType, LedgerProvider provider) {
    if (_type == newType) return;
    final cats = provider.topCategories(type: newType);
    final fallbackId = cats.isNotEmpty ? cats.first.id : 'gifts';
    setState(() {
      _type = newType;
      _categoryId = fallbackId;
      _subcategoryId = null;
      for (final s in _splits) {
        s.categoryId = fallbackId;
        s.subcategoryId = null;
      }
    });
  }

  double get _totalAmount => double.tryParse(_amountCtrl.text.trim()) ?? 0.0;

  double get _allocatedSplitAmount =>
      _splits.fold<double>(0.0, (sum, s) => sum + s.amount);

  double get _remainingSplitAmount => _totalAmount - _allocatedSplitAmount;

  void _toggleSplitMode(bool enabled, LedgerProvider provider) {
    setState(() {
      _isSplitMode = enabled;
      if (enabled && _splits.isEmpty) {
        final topCats = provider.topCategories(type: _type);
        final secondCat =
            topCats.length > 1 ? topCats[1].id : _categoryId;
        final total = _totalAmount;
        final half = total > 0 ? (total / 2) : 0.0;
        _splits.addAll([
          _SplitRowState(
            categoryId: _categoryId,
            subcategoryId: _subcategoryId,
            initialAmount: half > 0 ? half.toStringAsFixed(0) : '',
          ),
          _SplitRowState(
            categoryId: secondCat,
            subcategoryId: null,
            initialAmount:
                total > 0 ? (total - half).toStringAsFixed(0) : '',
          ),
        ]);
      }
    });
  }

  void _addSplitRow(LedgerProvider provider) {
    final rem = _remainingSplitAmount;
    final topCats = provider.topCategories(type: _type);
    final fallbackId = topCats.isNotEmpty ? topCats.first.id : _categoryId;
    setState(() {
      _splits.add(
        _SplitRowState(
          categoryId: fallbackId,
          initialAmount: rem > 0 ? rem.toStringAsFixed(rem % 1 == 0 ? 0 : 2) : '',
        ),
      );
    });
  }

  void _splitEvenly() {
    if (_splits.isEmpty || _totalAmount <= 0) return;
    final each = _totalAmount / _splits.length;
    setState(() {
      double running = 0;
      for (int i = 0; i < _splits.length; i++) {
        final val = i == _splits.length - 1
            ? (_totalAmount - running)
            : double.parse(each.toStringAsFixed(2));
        running += val;
        _splits[i].amountCtrl.text =
            val.toStringAsFixed(val % 1 == 0 ? 0 : 2);
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateTime,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _dateTime = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _dateTime.hour,
          _dateTime.minute,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dateTime),
    );
    if (picked != null) {
      setState(() {
        _dateTime = DateTime(
          _dateTime.year,
          _dateTime.month,
          _dateTime.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = _totalAmount;
    if (amount <= 0) {
      AppFeedback.showError(context, 'Enter a valid amount greater than 0');
      return;
    }

    List<TransactionSplit> finalSplits = const [];
    String primaryCat = _categoryId;
    String? primarySub = _subcategoryId;

    if (_isSplitMode) {
      if (_splits.length < 2) {
        AppFeedback.showError(context, 'Add at least 2 splits or turn off Split Bill');
        return;
      }
      if (_splits.any((s) => s.amount <= 0)) {
        AppFeedback.showError(context, 'Every split must have an amount > 0');
        return;
      }
      if (_remainingSplitAmount.abs() > 0.01) {
        AppFeedback.showError(
          context,
          'Split amounts must equal the total (${AppFormatters.formatCurrency(amount, symbol: context.read<LedgerProvider>().currencySymbol)})',
        );
        return;
      }
      finalSplits = _splits
          .map(
            (s) => TransactionSplit(
              categoryId: s.categoryId,
              subcategoryId: s.subcategoryId,
              amount: s.amount,
            ),
          )
          .toList();
      final largest = finalSplits.reduce((a, b) => a.amount >= b.amount ? a : b);
      primaryCat = largest.categoryId;
      primarySub = largest.subcategoryId;
    }

    setState(() => _saving = true);
    final tx = TransactionModel(
      id: widget.existing?.id ?? '',
      title: _titleCtrl.text.trim(),
      amount: amount,
      type: _type,
      categoryId: primaryCat,
      subcategoryId: primarySub,
      date: _dateTime,
      paymentMethod: _paymentMethod,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      merchant: widget.parsedReceipt?.merchant,
      isRecurring: _isRecurring,
      recurringFrequency: _isRecurring ? _recurringFreq : null,
      splits: finalSplits,
    );

    await context.read<LedgerProvider>().addOrUpdateTransaction(tx);
    if (mounted) {
      Navigator.of(context).pop();
      AppFeedback.showSuccess(
        context,
        widget.existing == null ? 'Transaction added' : 'Transaction updated',
      );
    }
  }

  Future<void> _delete() async {
    if (widget.existing == null) return;
    await context.read<LedgerProvider>().deleteTransaction(widget.existing!.id);
    if (mounted) {
      Navigator.of(context).pop();
      AppFeedback.showInfo(context, 'Transaction deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final sym = provider.currencySymbol;
    final topCats = provider.topCategories(type: _type);
    final subCats = provider.subcategoriesFor(_categoryId);
    final activeColor = _type == 'expense' ? AppColors.expense : AppColors.income;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.existing == null
                        ? 'New Transaction'
                        : 'Edit Transaction',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.existing != null)
                        IconButton(
                          onPressed: _delete,
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.danger),
                          tooltip: 'Delete Transaction',
                        ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Polished Expense | Income Tab Switcher
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Row(
                  children: [
                    _TypeChip(
                      label: 'Expense',
                      icon: Icons.arrow_upward_rounded,
                      selected: _type == 'expense',
                      color: AppColors.expense,
                      onTap: () => _switchType('expense', provider),
                    ),
                    _TypeChip(
                      label: 'Income',
                      icon: Icons.arrow_downward_rounded,
                      selected: _type == 'income',
                      color: AppColors.income,
                      onTap: () => _switchType('income', provider),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Hero Amount Input
              TextFormField(
                controller: _amountCtrl,
                autofocus: widget.existing == null && widget.parsedReceipt == null,
                onChanged: (_) {
                  if (_isSplitMode) setState(() {});
                },
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: activeColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  labelText: 'Total Amount',
                  prefixText: '$sym ',
                  prefixStyle: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: activeColor,
                  ),
                ),
                validator: (v) => (v == null || double.tryParse(v.trim()) == null)
                    ? 'Enter a valid amount'
                    : null,
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Title / Merchant',
                  hintText: _type == 'expense'
                      ? 'e.g. Supermarket, Coffee, Uber'
                      : 'e.g. Salary, Client Invoice',
                  prefixIcon: const Icon(Icons.edit_note_rounded),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: 14),

              // Split Bill Toggle
              Card(
                margin: EdgeInsets.zero,
                child: SwitchListTile(
                  dense: true,
                  secondary: Icon(
                    Icons.call_split_rounded,
                    color: _isSplitMode ? AppColors.secondary : null,
                  ),
                  title: const Text(
                    'Split across categories',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _isSplitMode
                        ? 'Allocate parts of this bill to multiple subcategories'
                        : 'e.g. Groceries + Home Supplies on one receipt',
                    style: theme.textTheme.bodySmall,
                  ),
                  value: _isSplitMode,
                  onChanged: (v) => _toggleSplitMode(v, provider),
                ),
              ),
              const SizedBox(height: 16),

              if (_isSplitMode) ...[
                _buildSplitEditor(theme, provider, topCats, sym),
              ] else ...[
                // Single Category Selector
                Text(
                  'Category',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: topCats.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, idx) {
                      final cat = topCats[idx];
                      final selected = cat.id == _categoryId;
                      final color = AppColors.fromHex(cat.colorHex);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _categoryId = cat.id;
                            _subcategoryId = null;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 90,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 8),
                          decoration: BoxDecoration(
                            color: selected
                                ? color.withValues(alpha: 0.16)
                                : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color:
                                  selected ? color : theme.colorScheme.outline,
                              width: selected ? 1.6 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CategoryIconWidget(
                                iconName: cat.iconName,
                                colorHex: cat.colorHex,
                                containerSize: 32,
                                size: 17,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                cat.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected ? color : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                if (subCats.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Subcategory',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: subCats.map((CategoryModel sub) {
                      final selected = sub.id == _subcategoryId;
                      final color = AppColors.fromHex(sub.colorHex);
                      return GestureDetector(
                        onTap: () => setState(() {
                          _subcategoryId = selected ? null : sub.id;
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: selected
                                ? color.withValues(alpha: 0.18)
                                : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  selected ? color : theme.colorScheme.outline,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CategoryIconWidget(
                                iconName: sub.iconName,
                                colorHex: sub.colorHex,
                                containerSize: 22,
                                size: 13,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                sub.name,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected ? color : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
              const SizedBox(height: 18),

              // Enhanced Payment Mode Dropdown with real payment icons & labels
              DropdownButtonFormField<String>(
                initialValue: _paymentMethod,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Payment Mode',
                  prefixIcon: Padding(
                    padding: const EdgeInsets.all(12),
                    child: PaymentMethodIcon(method: _paymentMethod, size: 18),
                  ),
                ),
                items: PaymentMethods.all
                    .map(
                      (m) => DropdownMenuItem(
                        value: m,
                        child: Row(
                          children: [
                            PaymentMethodIcon(method: m, size: 16),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                PaymentMethods.label(m),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _paymentMethod = v);
                },
              ),
              const SizedBox(height: 14),

              // Auto-selected Date & Time Pickers
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date',
                          prefixIcon:
                              Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                        child: Text(
                          AppFormatters.formatRelativeDate(_dateTime),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: _pickTime,
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Time',
                          prefixIcon: Icon(Icons.access_time_rounded, size: 18),
                        ),
                        child: Text(
                          DateFormat('h:mm a').format(_dateTime),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isRecurring,
                onChanged: (v) => setState(() => _isRecurring = v),
                title: const Text('Recurring Transaction'),
                subtitle: Text(
                  _isRecurring
                      ? 'Repeats $_recurringFreq'
                      : 'Mark for subscriptions, rent, or salary',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              if (_isRecurring) ...[
                DropdownButtonFormField<String>(
                  initialValue: _recurringFreq,
                  decoration: const InputDecoration(labelText: 'Frequency'),
                  items: const [
                    DropdownMenuItem(value: 'daily', child: Text('Daily')),
                    DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                    DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _recurringFreq = v);
                  },
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note (Optional)',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: activeColor,
                  ),
                  onPressed: _saving ? null : _save,
                  child: Text(
                    widget.existing == null
                        ? 'Save ${_type == 'expense' ? 'Expense' : 'Income'}'
                        : 'Update Transaction',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSplitEditor(
    ThemeData theme,
    LedgerProvider provider,
    List<CategoryModel> topCats,
    String sym,
  ) {
    final rem = _remainingSplitAmount;
    final balanced = rem.abs() <= 0.01 && _totalAmount > 0;
    final over = rem < -0.01;
    final statusColor = over
        ? AppColors.danger
        : balanced
            ? AppColors.income
            : AppColors.warning;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Allocation Status Bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: statusColor.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              Icon(
                balanced
                    ? Icons.check_circle_rounded
                    : Icons.pie_chart_outline_rounded,
                size: 18,
                color: statusColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  balanced
                      ? 'Split balanced (${AppFormatters.formatCurrency(_totalAmount, symbol: sym)})'
                      : over
                          ? 'Over by ${AppFormatters.formatCurrency(rem.abs(), symbol: sym)}'
                          : 'Remaining: ${AppFormatters.formatCurrency(rem, symbol: sym)}',
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              TextButton(
                onPressed: _splitEvenly,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Split Evenly'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Split Rows
        ...List.generate(_splits.length, (idx) {
          final split = _splits[idx];
          final splitSubs = provider.subcategoriesFor(split.categoryId);
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'Split ${idx + 1}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.secondary,
                        ),
                      ),
                      const Spacer(),
                      if (_splits.length > 2)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close_rounded,
                              size: 18, color: AppColors.danger),
                          onPressed: () {
                            setState(() {
                              _splits[idx].dispose();
                              _splits.removeAt(idx);
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<String>(
                          initialValue: topCats.any((c) => c.id == split.categoryId)
                              ? split.categoryId
                              : (topCats.isNotEmpty ? topCats.first.id : null),
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            isDense: true,
                          ),
                          items: topCats
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.id,
                                  child: Row(
                                    children: [
                                      CategoryIconWidget(
                                        iconName: c.iconName,
                                        colorHex: c.colorHex,
                                        containerSize: 22,
                                        size: 12,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          c.name,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() {
                                split.categoryId = v;
                                split.subcategoryId = null;
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: split.amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                          decoration: InputDecoration(
                            labelText: 'Amount',
                            prefixText: '$sym ',
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (splitSubs.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String?>(
                      initialValue: splitSubs.any((s) => s.id == split.subcategoryId)
                          ? split.subcategoryId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Subcategory',
                        isDense: true,
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('General (Category)'),
                        ),
                        ...splitSubs.map(
                          (s) => DropdownMenuItem<String?>(
                            value: s.id,
                            child: Row(
                              children: [
                                CategoryIconWidget(
                                  iconName: s.iconName,
                                  colorHex: s.colorHex,
                                  containerSize: 20,
                                  size: 11,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    s.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) =>
                          setState(() => split.subcategoryId = v),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),

        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _addSplitRow(provider),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add Another Split'),
          ),
        ),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : color,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : null,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
