import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/payment_methods.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../core/utils/formatters.dart';
import '../../../providers/ledger_provider.dart';
import '../../../services/import_service.dart';
import '../../../widgets/category_icon_widget.dart';

class ImportRestoreScreen extends StatefulWidget {
  final int initialTab;
  const ImportRestoreScreen({super.key, this.initialTab = 0});

  @override
  State<ImportRestoreScreen> createState() => _ImportRestoreScreenState();
}

class _ImportRestoreScreenState extends State<ImportRestoreScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  final ImportService _importService = ImportService();

  // JSON Restore State
  ParsedJsonBackup? _parsedBackup;
  String? _jsonFileName;
  bool _overwriteExisting = false;
  bool _restoring = false;

  // CSV Import State
  CsvTable? _csvTable;
  CsvColumnMapping? _mapping;
  String? _csvFileName;
  bool _importingCsv = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickJsonFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null) {
        if (mounted) AppFeedback.showError(context, 'Could not read file bytes');
        return;
      }
      final raw = utf8.decode(file.bytes!);
      _loadJsonRaw(raw, file.name);
    } catch (e) {
      if (mounted) AppFeedback.showError(context, 'File pick failed: $e');
    }
  }

  void _loadJsonRaw(String raw, String name) {
    try {
      final parsed = _importService.parseJsonBackup(raw);
      setState(() {
        _parsedBackup = parsed;
        _jsonFileName = name;
      });
    } catch (e) {
      AppFeedback.showError(context, 'Invalid JSON backup: $e');
    }
  }

  Future<void> _pickCsvFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null) {
        if (mounted) AppFeedback.showError(context, 'Could not read file bytes');
        return;
      }
      final raw = utf8.decode(file.bytes!, allowMalformed: true);
      _loadCsvRaw(raw, file.name);
    } catch (e) {
      if (mounted) AppFeedback.showError(context, 'File pick failed: $e');
    }
  }

  void _loadCsvRaw(String raw, String name) {
    try {
      final table = _importService.parseCsvTable(raw);
      final detected = _importService.autoDetectMapping(table.headers);
      setState(() {
        _csvTable = table;
        _mapping = detected;
        _csvFileName = name;
      });
    } catch (e) {
      AppFeedback.showError(context, 'Invalid CSV: $e');
    }
  }

  Future<void> _showPasteDialog({required bool isJson}) async {
    final ctrl = TextEditingController();
    final raw = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isJson ? 'Paste JSON Backup' : 'Paste CSV Statement'),
        content: TextField(
          controller: ctrl,
          maxLines: 10,
          decoration: InputDecoration(
            hintText: isJson
                ? '{"version": 2, "transactions": [...]}'
                : 'Date,Title,Amount,Type\n2026-12-22,Swiggy,350,expense',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Load'),
          ),
        ],
      ),
    );
    if (raw == null || raw.trim().isEmpty) return;
    if (isJson) {
      _loadJsonRaw(raw, 'pasted_backup.json');
    } else {
      _loadCsvRaw(raw, 'pasted_statement.csv');
    }
  }

  Future<void> _executeJsonRestore() async {
    if (_parsedBackup == null) return;
    setState(() => _restoring = true);
    try {
      final res = await context.read<LedgerProvider>().restoreFromJsonBackup(
            _parsedBackup!,
            overwriteExisting: _overwriteExisting,
          );
      if (mounted) {
        AppFeedback.showSuccess(
          context,
          'Restored ${res.transactionsRestored} transactions & ${res.categoriesRestored} custom categories',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) AppFeedback.showError(context, 'Restore failed: $e');
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  Future<void> _executeCsvImport(CsvImportPreview preview) async {
    if (preview.transactions.isEmpty) return;
    setState(() => _importingCsv = true);
    try {
      final count = await context
          .read<LedgerProvider>()
          .importTransactionsBatch(preview.transactions);
      if (mounted) {
        AppFeedback.showSuccess(
          context,
          'Imported $count transactions into Ledger',
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) AppFeedback.showError(context, 'CSV import failed: $e');
    } finally {
      if (mounted) setState(() => _importingCsv = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Import & Restore'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(icon: Icon(Icons.restore_rounded, size: 18), text: 'JSON Restore'),
            Tab(icon: Icon(Icons.table_view_rounded, size: 18), text: 'Bank / UPI CSV'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _buildJsonRestoreTab(context),
          _buildCsvImportTab(context, provider),
        ],
      ),
    );
  }

  Widget _buildJsonRestoreTab(BuildContext context) {
    final theme = Theme.of(context);
    final backup = _parsedBackup;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '1-Tap JSON Vault Restore',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Restore transactions, custom categories/subcategories, and budget ceilings from any Ledger JSON backup.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _pickJsonFile,
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('Choose .json File'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => _showPasteDialog(isJson: true),
                      icon: const Icon(Icons.content_paste_rounded, size: 18),
                      label: const Text('Paste'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (backup != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified_rounded,
                          color: AppColors.income, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _jsonFileName ?? 'Backup Verified',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        'v${backup.version}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    label: 'Transactions',
                    value: '${backup.transactions.length}',
                  ),
                  _InfoRow(
                    label: 'Custom Categories',
                    value: '${backup.customCategories.length}',
                  ),
                  _InfoRow(
                    label: 'Budget Config',
                    value: backup.budgetConfig != null
                        ? 'Included'
                        : 'Not included',
                  ),
                  if (backup.exportedAt != null)
                    _InfoRow(
                      label: 'Exported',
                      value: AppFormatters.formatRelativeDate(backup.exportedAt!),
                    ),
                  const Divider(height: 22),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _overwriteExisting,
                    onChanged: (v) => setState(() => _overwriteExisting = v),
                    title: const Text('Overwrite existing IDs'),
                    subtitle: Text(
                      _overwriteExisting
                          ? 'Matching IDs will be updated from backup'
                          : 'Safe Merge: skips existing IDs (recommended)',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: _restoring ? null : _executeJsonRestore,
                      icon: const Icon(Icons.restore_rounded),
                      label: Text(
                        _restoring
                            ? 'Restoring Vault...'
                            : 'Restore ${backup.transactions.length} Transactions',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCsvImportTab(BuildContext context, LedgerProvider provider) {
    final theme = Theme.of(context);
    final table = _csvTable;
    final mapping = _mapping;
    final preview = (table != null && mapping != null)
        ? _importService.mapCsvToTransactions(
            table: table,
            mapping: mapping,
            existingCategories: provider.allCategories,
          )
        : null;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Smart Bank & UPI CSV Importer',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Supports Ledger CSVs and bank statements (HDFC, ICICI, SBI, Axis, etc.) with auto-detected Date, Narration, Debit/Credit, and UPI/Category inference.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _pickCsvFile,
                        icon: const Icon(Icons.table_chart_rounded, size: 18),
                        label: const Text('Choose .csv File'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => _showPasteDialog(isJson: false),
                      icon: const Icon(Icons.content_paste_rounded, size: 18),
                      label: const Text('Paste'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (table != null && mapping != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Column Mapping (${_csvFileName ?? ''})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ColumnDropdown(
                    label: 'Date Column *',
                    headers: table.headers,
                    value: mapping.dateCol,
                    onChanged: (v) => setState(() => _mapping =
                        mapping.copyWith(dateCol: v, clearDate: v == null)),
                  ),
                  const SizedBox(height: 10),
                  _ColumnDropdown(
                    label: 'Title / Narration Column *',
                    headers: table.headers,
                    value: mapping.titleCol,
                    onChanged: (v) => setState(() => _mapping =
                        mapping.copyWith(titleCol: v, clearTitle: v == null)),
                  ),
                  const SizedBox(height: 10),
                  _ColumnDropdown(
                    label: 'Amount Column (if single column)',
                    headers: table.headers,
                    value: mapping.amountCol,
                    onChanged: (v) => setState(() => _mapping =
                        mapping.copyWith(amountCol: v, clearAmount: v == null)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _ColumnDropdown(
                          label: 'Debit / Withdrawal',
                          headers: table.headers,
                          value: mapping.debitCol,
                          onChanged: (v) => setState(() => _mapping =
                              mapping.copyWith(
                                  debitCol: v, clearDebit: v == null)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ColumnDropdown(
                          label: 'Credit / Deposit',
                          headers: table.headers,
                          value: mapping.creditCol,
                          onChanged: (v) => setState(() => _mapping =
                              mapping.copyWith(
                                  creditCol: v, clearCredit: v == null)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _ColumnDropdown(
                          label: 'Type (Optional)',
                          headers: table.headers,
                          value: mapping.typeCol,
                          onChanged: (v) => setState(() => _mapping =
                              mapping.copyWith(typeCol: v, clearType: v == null)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ColumnDropdown(
                          label: 'Payment Mode',
                          headers: table.headers,
                          value: mapping.paymentMethodCol,
                          onChanged: (v) => setState(() => _mapping =
                              mapping.copyWith(
                                  paymentMethodCol: v, clearPayment: v == null)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (preview != null) ...[
            const SizedBox(height: 16),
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
                          'Preview (${preview.transactions.length} valid)',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (preview.skippedRows > 0)
                          Text(
                            '${preview.skippedRows} skipped',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.warning,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...preview.transactions.take(5).map((tx) {
                      final cat = provider.categoryById(tx.categoryId);
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CategoryIconWidget(
                          iconName: cat.iconName,
                          colorHex: cat.colorHex,
                          containerSize: 32,
                          size: 15,
                        ),
                        title: Text(
                          tx.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Row(
                          children: [
                            Text(AppFormatters.formatIsoDate(tx.date)),
                            const SizedBox(width: 8),
                            PaymentMethodIcon(
                                method: tx.paymentMethod, size: 11),
                            const SizedBox(width: 4),
                            Text(tx.paymentMethod),
                          ],
                        ),
                        trailing: Text(
                          '${tx.isIncome ? '+' : '-'}${AppFormatters.formatCurrency(tx.amount, symbol: provider.currencySymbol)}',
                          style: TextStyle(
                            color: tx.isIncome
                                ? AppColors.income
                                : AppColors.expense,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed:
                            (_importingCsv || preview.transactions.isEmpty)
                                ? null
                                : () => _executeCsvImport(preview),
                        icon: const Icon(Icons.download_done_rounded),
                        label: Text(
                          _importingCsv
                              ? 'Importing...'
                              : 'Import ${preview.transactions.length} Transactions',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _ColumnDropdown extends StatelessWidget {
  final String label;
  final List<String> headers;
  final int? value;
  final ValueChanged<int?> onChanged;

  const _ColumnDropdown({
    required this.label,
    required this.headers,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, isDense: true),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('— None —')),
        ...List.generate(
          headers.length,
          (i) => DropdownMenuItem<int?>(
            value: i,
            child: Text(headers[i], overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }
}
