import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/ledger_provider.dart';
import '../../services/biometric_service.dart';

class AppLockWrapper extends StatefulWidget {
  final Widget child;
  const AppLockWrapper({super.key, required this.child});

  @override
  State<AppLockWrapper> createState() => _AppLockWrapperState();
}

class _AppLockWrapperState extends State<AppLockWrapper>
    with WidgetsBindingObserver {
  final BiometricService _biometricService = BiometricService();
  bool _unlocked = false;
  bool _checking = true;
  bool _promptActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkLock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final enabled = context.read<LedgerProvider>().isBiometricEnabled;
    if (!enabled) return;

    if (state == AppLifecycleState.paused && !_promptActive) {
      if (mounted) {
        setState(() {
          _unlocked = false;
        });
      }
    } else if (state == AppLifecycleState.resumed &&
        !_unlocked &&
        !_promptActive) {
      _checkLock();
    }
  }

  Future<void> _checkLock() async {
    final enabled = context.read<LedgerProvider>().isBiometricEnabled;
    if (!enabled) {
      if (mounted) {
        setState(() {
          _unlocked = true;
          _checking = false;
        });
      }
      return;
    }

    if (_promptActive) return;
    _promptActive = true;
    if (mounted) setState(() => _checking = true);

    final ok = await _biometricService.authenticate();
    _promptActive = false;

    if (mounted) {
      setState(() {
        _unlocked = ok;
        _checking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final biometricEnabled = context.watch<LedgerProvider>().isBiometricEnabled;
    if (!biometricEnabled || _unlocked) return widget.child;

    final theme = Theme.of(context);
    return Scaffold(
      body: Stack(
        children: [
          Center(
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.homeGlow.withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.fingerprint_rounded,
                      size: 44,
                      color: AppColors.primary,
                    ),
                  ).animate().scale(duration: 320.ms),
                  const SizedBox(height: 22),
                  Text(
                    'Ledger Vault Locked',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Authenticate with biometrics or device PIN to view your finances.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.textTheme.bodyMedium?.color
                          ?.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _checking ? null : _checkLock,
                    icon: const Icon(Icons.lock_open_rounded),
                    label: Text(_checking ? 'Verifying...' : 'Unlock Vault'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
