import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('About Ledger')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
        children: [
          // Brand Identity Hero Card
          Container(
            padding: const EdgeInsets.all(24),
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
            ),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset(
                    'assets/images/ledger_logo.png',
                    width: 84,
                    height: 84,
                    fit: BoxFit.cover,
                  ),
                ).animate().scale(duration: 320.ms),
                const SizedBox(height: 14),
                Text(
                  'Ledger',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Version 2.0.0 • Build 2010',
                    style: TextStyle(
                      color: AppColors.primaryLight,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Personal Finance Vault with hierarchical categories & subcategories, payday-aligned budgets, visual cashflow reports, and on-device receipt OCR.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    height: 1.45,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 240.ms),
          const SizedBox(height: 20),

          Text(
            'CORE CAPABILITIES',
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.58),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: const [
                _FeatureRow(
                  icon: Icons.category_rounded,
                  color: AppColors.accent,
                  title: '106-Item Niche Taxonomy',
                  subtitle: '20 top-level categories & 86 subcategories synced live with Supabase',
                ),
                Divider(height: 1),
                _FeatureRow(
                  icon: Icons.document_scanner_rounded,
                  color: AppColors.primary,
                  title: 'On-Device ML Kit OCR',
                  subtitle: 'Private receipt & UPI screenshot scanning without cloud uploads',
                ),
                Divider(height: 1),
                _FeatureRow(
                  icon: Icons.savings_rounded,
                  color: AppColors.secondary,
                  title: 'Payday-Aligned Budgets',
                  subtitle: 'Monthly ceilings, daily safe-to-spend, and category health rings',
                ),
                Divider(height: 1),
                _FeatureRow(
                  icon: Icons.bar_chart_rounded,
                  color: AppColors.income,
                  title: 'Deep Cashflow Analytics',
                  subtitle: 'Inflow/outflow trends, subcategory drilldowns & payment splits',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          Card(
            child: ListTile(
              leading: const Icon(Icons.layers_outlined, color: AppColors.primary),
              title: const Text('Open-Source Licenses',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('View Flutter & package attributions'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'Ledger',
                applicationVersion: '2.0.0 (Build 2010)',
                applicationIcon: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'assets/images/ledger_logo.png',
                      width: 48,
                      height: 48,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _FeatureRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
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
                  ?.withValues(alpha: 0.7),
            ),
      ),
    );
  }
}
