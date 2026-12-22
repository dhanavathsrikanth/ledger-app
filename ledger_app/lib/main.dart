import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/constants/app_theme.dart';
import 'core/constants/supabase_config.dart';
import 'providers/ledger_provider.dart';
import 'views/auth/app_lock_wrapper.dart';
import 'views/auth/complete_profile_screen.dart';
import 'views/auth/login_screen.dart';
import 'views/home/main_screen.dart';
import 'views/onboarding/onboarding_screen.dart';
import 'views/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  runApp(
    ChangeNotifierProvider(
      create: (_) => LedgerProvider()..initialize(),
      child: const LedgerApp(),
    ),
  );
}

class LedgerApp extends StatelessWidget {
  const LedgerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();

    return MaterialApp(
      title: 'Ledger',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: provider.themeMode,
      home: _RootRouter(provider: provider),
    );
  }
}

class _RootRouter extends StatefulWidget {
  final LedgerProvider provider;
  const _RootRouter({required this.provider});

  @override
  State<_RootRouter> createState() => _RootRouterState();
}

class _RootRouterState extends State<_RootRouter> {
  bool _minSplashDone = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _minSplashDone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final Widget target;

    if (!_minSplashDone || !provider.isInitialized) {
      target = const SplashScreen(key: ValueKey('splash'));
    } else if (!provider.hasSeenOnboarding && !provider.isSignedInOrGuest) {
      target = const OnboardingScreen(key: ValueKey('onboarding'));
    } else if (!provider.isSignedInOrGuest) {
      target = const LoginScreen(key: ValueKey('login'));
    } else if (provider.isAuthenticated && !provider.isProfileCompleted) {
      target = const CompleteProfileScreen(key: ValueKey('complete_profile'));
    } else {
      target = const AppLockWrapper(
        key: ValueKey('main'),
        child: MainScreen(),
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: target,
    );
  }
}
