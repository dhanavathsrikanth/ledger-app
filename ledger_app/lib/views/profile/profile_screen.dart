import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/currencies.dart';
import '../../core/utils/formatters.dart';
import '../../providers/ledger_provider.dart';
import 'screens/about_app_screen.dart';
import 'screens/activity_logs_screen.dart';
import 'screens/budget_ceilings_screen.dart';
import 'screens/category_management_screen.dart';
import 'screens/currency_selection_screen.dart';
import 'screens/edit_display_name_screen.dart';
import 'screens/export_ledger_screen.dart';
import 'screens/legal_compliance_screen.dart';
import 'screens/password_security_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currOption = AppCurrencies.bySymbol(provider.currencySymbol);
    final topCatsCount = provider.topCategories().length;
    final subCatsCount =
        provider.allCategories.where((c) => c.isSubcategory).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
        children: [
          // Hero Profile & Vault Summary Card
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
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primaryLight.withValues(alpha: 0.65),
                          width: 1.5,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.25),
                        child: Text(
                          provider.displayName.isNotEmpty
                              ? provider.displayName[0].toUpperCase()
                              : 'L',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            provider.displayName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            provider.isAuthenticated
                                ? (provider.profile?.email ?? 'Cloud Synced')
                                : 'Guest Mode • Local Vault',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: (provider.isAuthenticated
                                      ? AppColors.income
                                      : AppColors.primaryLight)
                                  .withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              provider.isAuthenticated
                                  ? 'Supabase Cloud Sync Active'
                                  : 'Offline Local Mode',
                              style: TextStyle(
                                color: provider.isAuthenticated
                                    ? AppColors.income
                                    : AppColors.primaryLight,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      tooltip: 'Edit Display Name',
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditDisplayNameScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _ProfileStat(
                        label: 'Transactions',
                        value: '${provider.transactions.length}',
                      ),
                      _ProfileStat(
                        label: 'Categories',
                        value: '$topCatsCount + $subCatsCount',
                      ),
                      _ProfileStat(
                        label: 'Currency',
                        value: '${currOption.flag} ${currOption.code}',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 240.ms),
          const SizedBox(height: 20),

          const _SectionHeader(title: 'APPEARANCE'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isDark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Theme Mode',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Icons.brightness_auto_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_rounded, size: 16),
                        ),
                      ],
                      selected: {provider.themeMode},
                      onSelectionChanged: (s) => provider.setThemeMode(s.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          const _SectionHeader(title: 'FINANCE & TAXONOMY'),
          Card(
            child: Column(
              children: [
                _NavTile(
                  icon: Icons.currency_exchange_rounded,
                  color: AppColors.primary,
                  title: 'Primary Currency',
                  subtitle: '${currOption.flag} ${currOption.code} — ${currOption.name}',
                  trailingBadge: currOption.symbol.trim(),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CurrencySelectionScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _NavTile(
                  icon: Icons.savings_outlined,
                  color: AppColors.secondary,
                  title: 'Budget Ceilings & Health',
                  subtitle: provider.budgetConfig.totalBudget > 0
                      ? 'Ceiling: ${AppFormatters.formatCompact(provider.budgetConfig.totalBudget, symbol: provider.currencySymbol)} • Reset day ${provider.budgetConfig.cycleStartDay}'
                      : 'Configure monthly limits & payday reset',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BudgetCeilingsScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _NavTile(
                  icon: Icons.category_outlined,
                  color: AppColors.accent,
                  title: 'Categories & Subcategories',
                  subtitle: '$topCatsCount categories • $subCatsCount subcategories',
                  trailingBadge: '${topCatsCount + subCatsCount}',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CategoryManagementScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const _SectionHeader(title: 'DATA & SECURITY'),
          Card(
            child: Column(
              children: [
                _NavTile(
                  icon: Icons.ios_share_rounded,
                  color: AppColors.info,
                  title: 'Export Ledger & Backup',
                  subtitle: 'CSV spreadsheet, text summary, or JSON vault',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ExportLedgerScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _NavTile(
                  icon: Icons.security_rounded,
                  color: AppColors.warning,
                  title: 'Security & App Lock',
                  subtitle: 'Biometrics, password reset & vault deletion',
                  trailingBadge: provider.isBiometricEnabled ? 'Lock On' : null,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PasswordSecurityScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _NavTile(
                  icon: Icons.history_rounded,
                  color: AppColors.primary,
                  title: 'Activity & Audit Logs',
                  subtitle: 'Track all platform actions, edits & security events',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ActivityLogsScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const _SectionHeader(title: 'ABOUT'),
          Card(
            child: Column(
              children: [
                _NavTile(
                  icon: Icons.gavel_rounded,
                  color: Colors.grey,
                  title: 'Legal & Privacy',
                  subtitle: 'Row-level security & on-device OCR policy',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const LegalComplianceScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                _NavTile(
                  icon: Icons.info_outline_rounded,
                  color: AppColors.primary,
                  title: 'About Ledger',
                  subtitle: 'Version 2.0.0',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AboutAppScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () async {
                await provider.signOut();
                if (context.mounted) Navigator.of(context).pop();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(color: AppColors.danger.withValues(alpha: 0.6)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                provider.isAuthenticated
                    ? Icons.logout_rounded
                    : Icons.login_rounded,
              ),
              label: Text(
                provider.isAuthenticated
                    ? 'Sign Out'
                    : 'Exit Guest Mode / Sign In',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.color
                  ?.withValues(alpha: 0.58),
            ),
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final String label;
  final String value;
  const _ProfileStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
      ],
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String? trailingBadge;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.trailingBadge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        subtitle,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.color
                  ?.withValues(alpha: 0.68),
            ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingBadge != null)
            Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                trailingBadge!,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
      onTap: onTap,
    );
  }
}
