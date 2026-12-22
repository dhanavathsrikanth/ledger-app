import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/transaction_model.dart';
import '../../../providers/ledger_provider.dart';
import '../../../services/audit_log_service.dart';
import '../../../services/export_service.dart';
import 'import_restore_screen.dart';

class ExportLedgerScreen extends StatefulWidget {
  const ExportLedgerScreen({super.key});

  @override
  State<ExportLedgerScreen> createState() => _ExportLedgerScreenState();
}

class _ExportLedgerScreenState extends State<ExportLedgerScreen> {
  final ExportService _exportService = ExportService();
  String _scope = 'all'; // 'all' | 'cycle' | 'month' | '7d'
  String _type = 'all'; // 'all' | 'expense' | 'income'
  bool _busy = false;

  List<TransactionModel> _filteredTransactions(LedgerProvider provider) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return provider.transactions.where((tx) {
      if (_type == 'expense' && !tx.isExpense) return false;
      if (_type == 'income' && !tx.isIncome) return false;

      if (_scope == 'cycle') {
        final start = provider.currentCycleStart;
        final end = provider.currentCycleEnd.add(const Duration(days: 1));
        if (tx.date.isBefore(start) || !tx.date.isBefore(end)) return false;
      } else if (_scope == 'month') {
        if (tx.date.year != now.year || tx.date.month != now.month) return false;
      } else if (_scope == '7d') {
        if (tx.date.isBefore(today.subtract(const Duration(days: 6)))) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) AppFeedback.showError(context, 'Export failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyToClipboard(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      AppFeedback.showSuccess(context, '$label copied to clipboard');
    }
  }

  void _showPreview(String title, String content) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        builder: (ctx, scrollCtrl) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _copyToClipboard(content, title);
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(ctx).colorScheme.outline),
                  ),
                  child: SingleChildScrollView(
                    controller: scrollCtrl,
                    child: SelectableText(
                      content,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sym = provider.currencySymbol;
    final scoped = _filteredTransactions(provider);

    double totalIn = 0;
    double totalOut = 0;
    for (final t in scoped) {
      if (t.isIncome) {
        totalIn += t.amount;
      } else {
        totalOut += t.amount;
      }
    }

    String buildCsv() => _exportService.buildCsv(
          transactions: scoped,
          categoryName: (id) => provider.categoryById(id).name,
          subcategoryName: (id) =>
              provider.maybeCategoryById(id)?.name ?? '',
        );

    String buildTxt() => _exportService.buildSummaryText(
          transactions: scoped,
          currencySymbol: sym,
          categoryName: (id) => provider.categoryById(id).name,
          subcategoryName: (id) =>
              provider.maybeCategoryById(id)?.name ?? '',
        );

    String buildJson() => _exportService.buildJsonBackup(
          transactions: scoped,
          categories: provider.allCategories,
          budgetConfig: provider.budgetConfig,
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Export Ledger & Backup')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
        children: [
          // Export Scope Summary Card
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
                    const Text(
                      'Export Scope',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${scoped.length} records',
                        style: const TextStyle(
                          color: AppColors.primaryLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _ScopeStat(
                      label: 'Inflows',
                      value: AppFormatters.formatCompact(totalIn, symbol: sym),
                      color: AppColors.income,
                    ),
                    _ScopeStat(
                      label: 'Outflows',
                      value: AppFormatters.formatCompact(totalOut, symbol: sym),
                      color: const Color(0xFFFDA4AF),
                    ),
                    _ScopeStat(
                      label: 'Net',
                      value: AppFormatters.formatCompact(
                        totalIn - totalOut,
                        symbol: sym,
                      ),
                      color: Colors.white,
                    ),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(duration: 240.ms),
          const SizedBox(height: 14),

          // Timeframe & Type Filters
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ScopeChip(
                  label: 'All Time',
                  selected: _scope == 'all',
                  onTap: () => setState(() => _scope = 'all'),
                ),
                _ScopeChip(
                  label: 'This Cycle',
                  selected: _scope == 'cycle',
                  onTap: () => setState(() => _scope = 'cycle'),
                ),
                _ScopeChip(
                  label: 'This Month',
                  selected: _scope == 'month',
                  onTap: () => setState(() => _scope = 'month'),
                ),
                _ScopeChip(
                  label: 'Last 7 Days',
                  selected: _scope == '7d',
                  onTap: () => setState(() => _scope = '7d'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'all', label: Text('All')),
                ButtonSegment(value: 'expense', label: Text('Expenses')),
                ButtonSegment(value: 'income', label: Text('Income')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
          ),
          const SizedBox(height: 18),

          _ExportCard(
            icon: Icons.table_chart_rounded,
            color: AppColors.primary,
            title: 'CSV Spreadsheet',
            subtitle:
                'Excel / Google Sheets ready with Category, Subcategory, Payment Mode & Notes.',
            busy: _busy,
            onShare: () => _run(
              () async {
                await _exportService.exportCsv(
                  transactions: scoped,
                  categoryName: (id) => provider.categoryById(id).name,
                  subcategoryName: (id) =>
                      provider.maybeCategoryById(id)?.name ?? '',
                );
                await AuditLogService.instance.log(
                  action: 'CSV Exported',
                  category: 'export',
                  details: 'Exported ${scoped.length} transactions to CSV',
                );
              },
            ),
            onPreview: () => _showPreview('CSV Preview', buildCsv()),
            onCopy: () => _copyToClipboard(buildCsv(), 'CSV'),
          ),
          _ExportCard(
            icon: Icons.summarize_rounded,
            color: AppColors.secondary,
            title: 'Readable Text Summary',
            subtitle:
                'Formatted report with inflows, outflows, net balance, and itemized transactions.',
            busy: _busy,
            onShare: () => _run(
              () => _exportService.exportSummaryText(
                transactions: scoped,
                currencySymbol: sym,
                categoryName: (id) => provider.categoryById(id).name,
                subcategoryName: (id) =>
                    provider.maybeCategoryById(id)?.name ?? '',
              ),
            ),
            onPreview: () => _showPreview('Summary Preview', buildTxt()),
            onCopy: () => _copyToClipboard(buildTxt(), 'Summary'),
          ),
          _ExportCard(
            icon: Icons.data_object_rounded,
            color: AppColors.accent,
            title: 'Full JSON Vault Backup',
            subtitle:
                'Structured backup of transactions, all categories/subcategories, and budget config.',
            busy: _busy,
            onShare: () => _run(
              () => _exportService.exportJsonBackup(
                transactions: scoped,
                categories: provider.allCategories,
                budgetConfig: provider.budgetConfig,
              ),
            ),
            onPreview: () => _showPreview('JSON Backup Preview', buildJson()),
            onCopy: () => _copyToClipboard(buildJson(), 'JSON Backup'),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.income.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.restore_rounded, color: AppColors.income),
              ),
              title: const Text(
                'Restore JSON Backup or Import Bank CSV',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Round-trip restore from Ledger JSON or import bank/UPI CSV statements with smart column mapping.',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ImportRestoreScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopeStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ScopeStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 14,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ScopeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ScopeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _ExportCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool busy;
  final VoidCallback onShare;
  final VoidCallback onPreview;
  final VoidCallback onCopy;

  const _ExportCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.busy,
    required this.onShare,
    required this.onPreview,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color
                              ?.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: busy ? null : onShare,
                    icon: const Icon(Icons.ios_share_rounded, size: 17),
                    label: const Text('Export / Share'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  onPressed: busy ? null : onPreview,
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  tooltip: 'Preview',
                ),
                const SizedBox(width: 4),
                IconButton.outlined(
                  onPressed: busy ? null : onCopy,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  tooltip: 'Copy to clipboard',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
