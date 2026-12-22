import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';

class LegalComplianceScreen extends StatelessWidget {
  const LegalComplianceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Legal & Privacy')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
        children: [
          // Privacy Hero Card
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
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.income.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.privacy_tip_rounded,
                    color: AppColors.income,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Privacy-First Architecture',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Your financial records belong solely to you — isolated by Row-Level Security and on-device OCR.',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 240.ms),
          const SizedBox(height: 18),

          _LegalCard(
            icon: Icons.cloud_done_outlined,
            color: AppColors.primary,
            title: 'Cloud Isolation (Supabase RLS)',
            body:
                'All cloud-synced tables (profiles, transactions, categories, and budget_configs) enforce PostgreSQL Row-Level Security (auth.uid() = user_id). Only your authenticated session can read, insert, update, or delete your records.',
          ),
          _LegalCard(
            icon: Icons.document_scanner_outlined,
            color: AppColors.accent,
            title: 'On-Device Receipt OCR',
            body:
                'Receipt and UPI screenshot scanning runs locally on your device via Google ML Kit Text Recognition. Raw receipt images are never uploaded to external servers or third-party AI APIs.',
          ),
          _LegalCard(
            icon: Icons.phonelink_lock_rounded,
            color: AppColors.income,
            title: 'Local Vault & Backup Protection',
            body:
                'Android cloud auto-backup (android:allowBackup) is explicitly disabled in the manifest to prevent unencrypted ADB or cloud backup extraction of local preferences. You can also enable Biometric / PIN App Lock anytime.',
          ),
          _LegalCard(
            icon: Icons.delete_sweep_outlined,
            color: AppColors.warning,
            title: 'Data Portability & Right to Erasure',
            body:
                'You can export your complete vault in CSV, readable text, or JSON format at any time from Export Ledger & Backup, or permanently erase your account and all cloud records from Security & App Lock.',
          ),
          _LegalCard(
            icon: Icons.description_outlined,
            color: AppColors.secondary,
            title: 'Terms of Use & Disclaimer',
            body:
                'Ledger is a personal finance tracking tool and does not provide regulated financial, tax, or investment advice. Always verify tax and accounting filings with a qualified professional.',
          ),
        ],
      ),
    );
  }
}

class _LegalCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String body;

  const _LegalCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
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
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              body,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.5,
                color: theme.textTheme.bodySmall?.color
                    ?.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
