import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../services/audit_log_service.dart';

class ActivityLogsScreen extends StatefulWidget {
  const ActivityLogsScreen({super.key});

  @override
  State<ActivityLogsScreen> createState() => _ActivityLogsScreenState();
}

class _ActivityLogsScreenState extends State<ActivityLogsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<ActivityLogEntry> _logs = [];
  bool _loading = true;
  String _categoryFilter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await AuditLogService.instance.fetchLogs();
    if (mounted) {
      setState(() {
        _logs = data;
        _loading = false;
      });
    }
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Activity Logs?'),
        content: const Text(
          'This removes your recorded activity history from this device and Supabase.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear Logs'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AuditLogService.instance.clearLogs();
    await _load();
    if (mounted) AppFeedback.showInfo(context, 'Activity logs cleared');
  }

  Future<void> _copyLogs(List<ActivityLogEntry> items) async {
    final buf = StringBuffer();
    for (final l in items) {
      buf.writeln(
        '${DateFormat('yyyy-MM-dd HH:mm:ss').format(l.createdAt)} | [${l.category.toUpperCase()}] ${l.action} — ${l.details}',
      );
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (mounted) AppFeedback.showSuccess(context, 'Logs copied to clipboard');
  }

  (IconData, Color) _styleForCategory(String cat) {
    switch (cat) {
      case 'security':
        return (Icons.security_rounded, AppColors.warning);
      case 'auth':
        return (Icons.person_outline_rounded, AppColors.primary);
      case 'transaction':
        return (Icons.receipt_long_rounded, AppColors.income);
      case 'budget':
        return (Icons.savings_outlined, AppColors.secondary);
      case 'category':
        return (Icons.category_outlined, AppColors.accent);
      case 'export':
        return (Icons.ios_share_rounded, AppColors.info);
      default:
        return (Icons.history_rounded, Colors.grey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = _searchCtrl.text.trim().toLowerCase();

    final filtered = _logs.where((l) {
      if (_categoryFilter != 'all' && l.category != _categoryFilter) {
        return false;
      }
      if (q.isNotEmpty) {
        return l.action.toLowerCase().contains(q) ||
            l.details.toLowerCase().contains(q) ||
            l.category.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity & Audit Logs'),
        actions: [
          if (filtered.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.copy_rounded, size: 20),
              tooltip: 'Copy Logs',
              onPressed: () => _copyLogs(filtered),
            ),
          if (_logs.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined, size: 22),
              tooltip: 'Clear Logs',
              onPressed: _clearAll,
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search actions, changes, timestamps...',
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
                SizedBox(
                  height: 34,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      'all',
                      'security',
                      'transaction',
                      'budget',
                      'category',
                      'auth',
                      'export',
                    ].map((cat) {
                      final label = cat == 'all'
                          ? 'All (${_logs.length})'
                          : '${cat[0].toUpperCase()}${cat.substring(1)}';
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: _categoryFilter == cat,
                          onSelected: (_) =>
                              setState(() => _categoryFilter = cat),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.history_toggle_off_rounded,
                                size: 42,
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.6),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No activity logs yet',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Actions like logins, transactions, budget updates, and security changes will appear here.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
                          itemCount: filtered.length,
                          itemBuilder: (context, idx) {
                            final entry = filtered[idx];
                            final (icon, color) =
                                _styleForCategory(entry.category);
                            final ts = DateFormat('MMM d • h:mm:ss a')
                                .format(entry.createdAt);

                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                leading: Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Icon(icon, color: color, size: 19),
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        entry.action,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13.5),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        entry.category.toUpperCase(),
                                        style: TextStyle(
                                          color: color,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.details,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        ts,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: theme
                                              .textTheme.bodySmall?.color
                                              ?.withValues(alpha: 0.55),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ).animate().fadeIn(
                                  delay: (idx < 10 ? 20 * idx : 0).ms,
                                  duration: 180.ms,
                                );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
