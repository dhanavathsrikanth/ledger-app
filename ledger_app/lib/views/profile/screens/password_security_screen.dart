import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../providers/ledger_provider.dart';
import '../../../services/audit_log_service.dart';
import '../../../services/auth_service.dart';
import '../../../services/biometric_service.dart';
import '../../../services/supabase_service.dart';

class PasswordSecurityScreen extends StatefulWidget {
  const PasswordSecurityScreen({super.key});

  @override
  State<PasswordSecurityScreen> createState() => _PasswordSecurityScreenState();
}

class _PasswordSecurityScreenState extends State<PasswordSecurityScreen> {
  final BiometricService _biometricService = BiometricService();
  final AuthService _authService = AuthService();
  final SupabaseService _supabaseService = SupabaseService();

  String _capabilityText = 'Checking device hardware...';
  bool _deviceSupported = false;

  @override
  void initState() {
    super.initState();
    _loadCapability();
  }

  Future<void> _loadCapability() async {
    final supported = await _biometricService.isDeviceSupported();
    final summary = await _biometricService.getCapabilitySummary();
    if (mounted) {
      setState(() {
        _deviceSupported = supported;
        _capabilityText = summary;
      });
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    final provider = context.read<LedgerProvider>();
    if (value) {
      if (!_deviceSupported) {
        if (mounted) {
          AppFeedback.showError(
            context,
            _capabilityText,
          );
        }
        return;
      }
      final ok = await _biometricService.authenticate(
        reason: 'Confirm fingerprint or PIN to enable App Lock',
      );
      if (!ok) {
        if (mounted) {
          AppFeedback.showError(context, 'Authentication cancelled or failed');
        }
        return;
      }
      await provider.setBiometricEnabled(true);
      if (mounted) {
        AppFeedback.showSuccess(context, 'App Lock enabled');
      }
    } else {
      await provider.setBiometricEnabled(false);
      if (mounted) {
        AppFeedback.showInfo(context, 'App Lock disabled');
      }
    }
  }

  Future<void> _testBiometric() async {
    final ok = await _biometricService.authenticate(
      reason: 'Testing Ledger biometric & PIN lock',
    );
    await AuditLogService.instance.log(
      action: ok ? 'Biometric Test Passed' : 'Biometric Test Failed',
      category: 'security',
      details: ok
          ? 'Manual biometric/PIN verification succeeded'
          : 'Manual biometric/PIN verification failed or cancelled',
    );
    if (!mounted) return;
    if (ok) {
      AppFeedback.showSuccess(context, 'Biometric / PIN verification passed!');
    } else {
      AppFeedback.showError(context, 'Verification failed or unavailable');
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final newPassword = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New Password',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
                validator: (v) => (v == null || v.length < 6)
                    ? 'Minimum 6 characters'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm New Password',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
                validator: (v) =>
                    v != passCtrl.text ? 'Passwords do not match' : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, passCtrl.text);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (newPassword == null || !mounted) return;
    try {
      await _authService.updatePassword(newPassword);
      await AuditLogService.instance.log(
        action: 'Password Updated',
        category: 'security',
        details: 'Account password was changed from Security & App Lock',
      );
      if (mounted) {
        AppFeedback.showSuccess(context, 'Password updated successfully');
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Failed to update password: $e');
      }
    }
  }

  Future<void> _clearCache() async {
    await _supabaseService.clearLocalCache();
    await AuditLogService.instance.log(
      action: 'Local Cache Cleared',
      category: 'security',
      details: 'Cleared local SharedPreferences vault cache',
    );
    if (!mounted) return;
    final provider = context.read<LedgerProvider>();
    if (provider.isAuthenticated) {
      await provider.loadCloudData();
    } else {
      await provider.loadLocalData();
    }
    if (mounted) {
      AppFeedback.showSuccess(context, 'Local cache cleared & refreshed');
    }
  }

  Future<void> _showDeleteDialog() async {
    String reason = 'No longer needed';
    final feedbackCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account & Cloud Vault?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Permanently delete your user profile and irreversibly wipe all transactions, custom categories, and budgets stored on the cloud.',
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: reason,
              decoration: const InputDecoration(labelText: 'Reason'),
              items: const [
                DropdownMenuItem(
                    value: 'No longer needed', child: Text('No longer needed')),
                DropdownMenuItem(
                    value: 'Switching apps', child: Text('Switching apps')),
                DropdownMenuItem(
                    value: 'Privacy concerns', child: Text('Privacy concerns')),
                DropdownMenuItem(value: 'Other', child: Text('Other')),
              ],
              onChanged: (v) {
                if (v != null) reason = v;
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: feedbackCtrl,
              decoration: const InputDecoration(
                labelText: 'Feedback (Optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Permanently Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await context.read<LedgerProvider>().deleteAccount(
            reason: reason,
            feedback: feedbackCtrl.text.trim().isEmpty
                ? null
                : feedbackCtrl.text.trim(),
          );
      if (mounted) {
        Navigator.of(context).popUntil((r) => r.isFirst);
        AppFeedback.showInfo(context, 'Account and vault deleted');
      }
    } catch (e) {
      if (mounted) {
        AppFeedback.showError(context, 'Failed to delete account: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lockOn = provider.isBiometricEnabled;

    return Scaffold(
      appBar: AppBar(title: const Text('Security & App Lock')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
        children: [
          // Security Status Hero Banner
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
                color: (lockOn ? AppColors.income : AppColors.primary)
                    .withValues(alpha: 0.38),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (lockOn ? AppColors.income : AppColors.primary)
                        .withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    lockOn
                        ? Icons.verified_user_rounded
                        : Icons.shield_outlined,
                    color: lockOn ? AppColors.income : AppColors.primaryLight,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lockOn ? 'Vault Lock Active' : 'Standard Protection',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        lockOn
                            ? 'Requires authentication on launch & resume'
                            : 'Enable App Lock below to guard your finances',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 240.ms),
          const SizedBox(height: 20),

          const _SecHeader(title: 'APP LOCK & BIOMETRICS'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.fingerprint_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Biometric / App Lock',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(_capabilityText),
                  value: lockOn,
                  onChanged: _toggleBiometric,
                ),
                if (_deviceSupported) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.phonelink_lock_rounded,
                        color: AppColors.accent),
                    title: const Text('Test Biometric / PIN Prompt'),
                    subtitle: const Text('Verify device lock works properly'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _testBiometric,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          const _SecHeader(title: 'ACCOUNT & AUTHENTICATION'),
          Card(
            child: Column(
              children: [
                if (provider.isAuthenticated) ...[
                  ListTile(
                    leading: const Icon(Icons.password_rounded,
                        color: AppColors.primary),
                    title: const Text('Change Password',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text('Update your Supabase account password'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showChangePasswordDialog,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.lock_reset_rounded,
                        color: AppColors.secondary),
                    title: const Text('Send Password Reset Email',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(provider.profile?.email ?? ''),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () async {
                      final email = provider.profile?.email;
                      if (email == null) return;
                      await _authService.sendPasswordReset(email);
                      if (context.mounted) {
                        AppFeedback.showSuccess(
                          context,
                          'Password reset email sent to $email',
                        );
                      }
                    },
                  ),
                  const Divider(height: 1),
                ],
                ListTile(
                  leading: const Icon(Icons.cleaning_services_rounded,
                      color: AppColors.info),
                  title: const Text('Clear Local Cache',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    provider.isAuthenticated
                        ? 'Clears offline cache and re-syncs from cloud'
                        : 'Clears local guest vault data',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _clearCache,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const _SecHeader(title: 'PRIVACY SAFEGUARDS'),
          Card(
            child: Column(
              children: const [
                ListTile(
                  leading: Icon(Icons.verified_outlined, color: AppColors.income),
                  title: Text('Android Cloud Backup Disabled'),
                  subtitle: Text('allowBackup=false prevents unencrypted ADB backups'),
                ),
                Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.security_update_good_rounded,
                      color: AppColors.income),
                  title: Text('Supabase Row-Level Security'),
                  subtitle: Text('All cloud queries are isolated to your user ID'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const _SecHeader(title: 'DANGER ZONE'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete_forever_rounded,
                  color: AppColors.danger),
              title: const Text(
                'Delete Account & Cloud Vault',
                style: TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: const Text('Irreversibly erase all cloud & local data'),
              onTap: _showDeleteDialog,
            ),
          ),
        ],
      ),
    );
  }
}

class _SecHeader extends StatelessWidget {
  final String title;
  const _SecHeader({required this.title});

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
