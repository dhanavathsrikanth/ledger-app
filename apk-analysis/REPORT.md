# Ledger Android APK — static reverse engineering

## APK identity

- File: `Downloads/app (1).apk` (98,900,367 bytes).
- App: Ledger, package `com.ledgerfinance.app`.
- Version: 1.6.3, build 2009; minimum Android API 24 and target API 36.
- Flutter release build, with Dart ahead-of-time (AOT) compilation for ARM64, ARMv7 and x86-64. Android entry point is `MainActivity.kt`, extending `FlutterFragmentActivity`. Its constructor is the only declared method.

## Reconstructed architecture

The recovered Flutter package is `ledger`. It contains `main.dart`, views, widgets, models, a `LedgerProvider` and dedicated auth, Supabase, receipt scanner, biometric, analytics and crash reporting services. This supports a provider-based UI and a service layer for persistence and device integrations.

Likely user flow, reconstructed from the named screens and messages:

1. Launch and onboarding, with email/password login or signup, Google Sign-In, or guest mode.
2. Complete a profile with display name, currency, optional opening balance and monthly budget.
3. Open the main navigation with Overview, Ledger, Budgets and Reports tabs. Profile provides settings and account actions.
4. Manually add/edit/delete income or expense transactions, or launch a receipt scan to fill the transaction form. Categories can be created and deleted, with historical category labels preserved according to UI copy.
5. View income, spending, net balance, category breakdowns, spending ceilings and reports. Configure total monthly and per-category ceilings and a budget reset date aligned with payday.
6. Export and share CSV (Excel/Sheets), plain-text summaries or JSON backup files.

## Persistence and backend

- Supabase endpoint: `https://cjeipohfezjbcvycfgco.supabase.co`.
- Recovered Supabase routes include auth, REST, realtime, storage and functions. SDK route strings alone do not establish that every route is actively used.
- Recovered table names: `profiles`, `transactions`, `categories`, `budget_configs`; `category_budgets` is a recovered identifier and may be a column or data structure.
- Transaction-related recovered fields include `user_id`, `title`, `description`, `amount`, `category_id`, `transaction_type`, `payment_method`, `is_recurring`, `timestamp`, `created_at`, `updated_at`.
- Profile/budget identifiers include `display_name`, `is_completed`, `has_initial_balance`, `total_budget`, `category_budgets`.
- Recovered methods: `fetchTransactions`, `streamTransactions`, `saveTransaction`, `deleteTransaction`, `fetchCategories`, `streamCategories`, `saveCategory`, `deleteCategory`, `fetchProfile`, `ensureProfile`, `fetchBudget`, `saveBudgetConfig`, `deleteAccountAndData`.
- The app contains shared_preferences bindings, local guest/cache messaging, sync timestamps, realtime error messages and retry/fallback messages. These support an offline cache plus cloud synchronization design. Exact conflict handling and encryption are unverified.
- Authentication is Supabase-based, with `signInWithPassword`, password resets and Google Sign-In, plus `io.supabase.ledgerfinance://login-callback` in the Android manifest.
- `delete_user_account` is a recovered RPC/function identifier. Its backend implementation and actual deletion behavior are unverified.

## Receipt scanning

`ReceiptScannerService`, `ParsedReceipt`, `captureAndScanReceipt`, `parseReceiptText`, and `onReceiptParsed` appear in the compiled image. The APK bundles Google ML Kit OCR Latin-script detection/recognition models and a native OCR pipeline. The UI supports camera capture or receipt screenshot/invoice image selection and describes on-device extraction of receipt details, with results used to fill the transaction dialog. No external generative AI service was established by this analysis.

## Device integrations and privacy observations

- Biometrics/app lock via local_auth with `pref_biometrics` and a biometric service.
- Firebase Analytics and Crashlytics are present, including collection controls and analytics event names for transactions, budgets, onboarding and account deletion. Their runtime configuration and transmitted payloads were not observed.
- Android permissions include internet, network state, camera, biometric/fingerprint, wake lock, and advertising-ID/attribution permissions supplied by dependencies.
- Android manifest declares `allowBackup=true`.
- UI text claims encryption and restricted network communications; the static evidence does not verify those claims. SharedPreferences alone does not establish encrypted local financial storage. No backend authorization or row-level security policies were inspected.

## Recovered files and limitations

- `manifest-decoded.xml`: decoded Android binary XML manifest.
- `dart-aot-strings.txt`: recoverable printable strings from ARM64 `libapp.so`, including methods, identifiers, UI copy and source paths. This file may include embedded service configuration.
- `classes.dex.strings.txt`, `classes2.dex.strings.txt`: Android DEX string tables.
- `main-activity.txt`: recovered Android activity class, superclass, constructor and bytecode.
- `inspect_apk.py`: reproducible extraction and manifest decoding script.
- `libapp.so`, `classes.dex`, `classes2.dex`, `AndroidManifest.xml`: extracted original binaries.

The code is compiled Flutter AOT machine code. Original Dart source and precise function bodies were not fully reconstructed. Android shell decompiler tools were unavailable and package installation failed due to DNS/network restrictions. This analysis was static; the application was not installed, executed or connected to its backend. Conclusions distinguish recovered evidence from inferred behavior.
