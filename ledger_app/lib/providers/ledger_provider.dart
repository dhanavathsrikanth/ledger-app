import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../core/constants/default_categories.dart';
import '../core/utils/formatters.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/profile_model.dart';
import '../models/transaction_model.dart';
import '../services/audit_log_service.dart';
import '../services/auth_service.dart';
import '../services/biometric_service.dart';
import '../services/import_service.dart';
import '../services/native_widget_service.dart';
import '../services/supabase_service.dart';

class LedgerProvider extends ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();
  final AuthService _authService = AuthService();
  final BiometricService _biometricService = BiometricService();
  final Uuid _uuid = const Uuid();
  StreamSubscription<AuthState>? _authSub;
  RealtimeChannel? _realtimeChannel;
  Timer? _txDebounce;
  Timer? _catDebounce;
  Timer? _budgetDebounce;
  Timer? _profileDebounce;
  bool _isRealtimeConnected = false;
  Set<String> _skippedRecurringKeys = {};

  static const _prefOnboardingKey = 'pref_onboarding_seen';
  static const _prefGuestKey = 'pref_guest_mode';
  static const _prefThemeKey = 'pref_theme_mode';
  static const _prefSkippedRecurringKey = 'pref_skipped_recurring';

  bool _isInitialized = false;
  bool _isLoading = false;
  bool _hasSeenOnboarding = false;
  bool _isGuestMode = false;
  bool _isBiometricEnabled = false;
  ThemeMode _themeMode = ThemeMode.dark;

  UserProfileModel? _profile;
  List<TransactionModel> _transactions = [];
  List<CategoryModel> _customCategories = [];
  BudgetConfigModel _budgetConfig = const BudgetConfigModel();

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  bool get hasSeenOnboarding => _hasSeenOnboarding;
  bool get isGuestMode => _isGuestMode;
  bool get isAuthenticated => _authService.currentUser != null;
  bool get isSignedInOrGuest => isAuthenticated || _isGuestMode;
  bool get isRealtimeConnected => _isRealtimeConnected;
  bool get isBiometricEnabled => _isBiometricEnabled;
  ThemeMode get themeMode => _themeMode;

  UserProfileModel? get profile => _profile;
  String get currencySymbol => _profile?.currencySymbol ?? '₹';
  String get displayName => _profile?.displayName ?? 'Ledger User';
  bool get isProfileCompleted => _profile?.isCompleted ?? false;

  List<TransactionModel> get transactions => List.unmodifiable(_transactions);
  BudgetConfigModel get budgetConfig => _budgetConfig;

  /// Live DB-driven taxonomy (global rows + user custom rows), falling back to
  /// built-in defaults only if offline with an empty local cache.
  List<CategoryModel> get allCategories {
    final source = _customCategories.isNotEmpty
        ? _customCategories
        : DefaultCategories.all;
    final list = List<CategoryModel>.from(source);
    list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return list;
  }

  List<CategoryModel> topCategories({String? type}) {
    return allCategories.where((c) {
      if (c.isSubcategory) return false;
      if (type != null && c.type != type) return false;
      return true;
    }).toList();
  }

  List<CategoryModel> subcategoriesFor(String parentId) {
    return allCategories
        .where((c) => c.parentId == parentId)
        .toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  CategoryModel categoryById(String id) {
    return allCategories.firstWhere(
      (c) => c.id == id,
      orElse: () => const CategoryModel(
        id: 'unknown',
        name: 'General',
        type: 'expense',
        iconName: 'category',
        colorHex: '#64748B',
      ),
    );
  }

  CategoryModel? maybeCategoryById(String? id) {
    if (id == null || id.isEmpty) return null;
    try {
      return allCategories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  // ===========================================================================
  // INITIALIZATION
  // ===========================================================================

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    _hasSeenOnboarding = prefs.getBool(_prefOnboardingKey) ?? false;
    _isGuestMode = prefs.getBool(_prefGuestKey) ?? false;
    _isBiometricEnabled = await _biometricService.isBiometricEnabled();
    _skippedRecurringKeys =
        (prefs.getStringList(_prefSkippedRecurringKey) ?? const []).toSet();

    final themeStr = prefs.getString(_prefThemeKey) ?? 'dark';
    _themeMode = themeStr == 'light'
        ? ThemeMode.light
        : themeStr == 'system'
            ? ThemeMode.system
            : ThemeMode.dark;

    _authSub?.cancel();
    _authSub = _authService.authStateChanges.listen((data) async {
      final event = data.event;
      if (event == AuthChangeEvent.signedIn ||
          event == AuthChangeEvent.tokenRefreshed) {
        if (_isGuestMode) {
          _isGuestMode = false;
          final p = await SharedPreferences.getInstance();
          await p.setBool(_prefGuestKey, false);
        }
        await loadCloudData();
      } else if (event == AuthChangeEvent.signedOut) {
        _profile = null;
        _transactions = [];
        _customCategories = [];
        _budgetConfig = const BudgetConfigModel();
        notifyListeners();
      }
    });

    if (isAuthenticated) {
      _isGuestMode = false;
      await prefs.setBool(_prefGuestKey, false);
      await loadCloudData();
    } else if (_isGuestMode) {
      await loadLocalData();
    }

    _isInitialized = true;
    _isLoading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _txDebounce?.cancel();
    _catDebounce?.cancel();
    _budgetDebounce?.cancel();
    _profileDebounce?.cancel();
    _supabaseService.unsubscribeChannel(_realtimeChannel);
    super.dispose();
  }

  void _ensureRealtimeSubscription(String userId) {
    _supabaseService.unsubscribeChannel(_realtimeChannel);
    _realtimeChannel = _supabaseService.subscribeToVaultChanges(
      userId: userId,
      onTransactionsChanged: () {
        _txDebounce?.cancel();
        _txDebounce = Timer(const Duration(milliseconds: 250), () async {
          _transactions = await _supabaseService.fetchTransactions();
          notifyListeners();
        });
      },
      onCategoriesChanged: () {
        _catDebounce?.cancel();
        _catDebounce = Timer(const Duration(milliseconds: 250), () async {
          _customCategories = await _supabaseService.fetchCategories();
          notifyListeners();
        });
      },
      onBudgetChanged: () {
        _budgetDebounce?.cancel();
        _budgetDebounce = Timer(const Duration(milliseconds: 250), () async {
          _budgetConfig = await _supabaseService.fetchBudget() ??
              const BudgetConfigModel();
          notifyListeners();
        });
      },
      onProfileChanged: () {
        _profileDebounce?.cancel();
        _profileDebounce = Timer(const Duration(milliseconds: 250), () async {
          final p = await _supabaseService.fetchProfile(userId: userId);
          if (p != null) {
            _profile = p;
            notifyListeners();
          }
        });
      },
      onStatusChanged: (status) {
        final connected = status == RealtimeSubscribeStatus.subscribed;
        if (_isRealtimeConnected != connected) {
          _isRealtimeConnected = connected;
          notifyListeners();
        }
      },
    );
  }

  Future<void> loadCloudData() async {
    final user = _authService.currentUser;
    if (user == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      _profile = await _supabaseService.ensureProfile(
        userId: user.id,
        email: user.email,
        displayName: user.userMetadata?['full_name']?.toString(),
      );
      _transactions = await _supabaseService.fetchTransactions();
      _customCategories = await _supabaseService.fetchCategories();
      _budgetConfig =
          await _supabaseService.fetchBudget() ?? const BudgetConfigModel();
      _ensureRealtimeSubscription(user.id);
    } catch (_) {
      await loadLocalData();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadLocalData() async {
    _profile = await _supabaseService.loadCachedProfile() ??
        const UserProfileModel(
          id: 'guest',
          displayName: 'Guest Vault',
          currencySymbol: '₹',
          isCompleted: true,
        );
    _transactions = await _supabaseService.loadCachedTransactions();
    _customCategories = await _supabaseService.fetchCategories();
    _budgetConfig = await _supabaseService.loadCachedBudget() ??
        const BudgetConfigModel();
    notifyListeners();
  }

  Future<void> markOnboardingSeen() async {
    _hasSeenOnboarding = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefOnboardingKey, true);
    notifyListeners();
  }

  Future<void> enterGuestMode() async {
    _isGuestMode = true;
    _hasSeenOnboarding = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefGuestKey, true);
    await prefs.setBool(_prefOnboardingKey, true);
    await loadLocalData();
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefThemeKey,
      mode == ThemeMode.light
          ? 'light'
          : mode == ThemeMode.system
              ? 'system'
              : 'dark',
    );
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    _isBiometricEnabled = enabled;
    await _biometricService.setBiometricEnabled(enabled);
    await AuditLogService.instance.log(
      action: enabled ? 'App Lock Enabled' : 'App Lock Disabled',
      category: 'security',
      details: enabled
          ? 'Biometric / device PIN lock enabled'
          : 'Biometric / device PIN lock disabled',
    );
    notifyListeners();
  }

  // ===========================================================================
  // PROFILE & BUDGET
  // ===========================================================================

  Future<void> completeProfileSetup({
    required String displayName,
    required String currencySymbol,
    double? openingBalance,
    double? monthlyBudget,
  }) async {
    final current = _profile ??
        UserProfileModel(
          id: _authService.currentUser?.id ?? 'guest',
          email: _authService.currentUser?.email,
        );
    _profile = current.copyWith(
      displayName: displayName.trim(),
      currencySymbol: currencySymbol,
      isCompleted: true,
    );
    await _supabaseService.saveProfile(_profile!);

    if (monthlyBudget != null && monthlyBudget > 0) {
      await saveBudgetConfig(
        _budgetConfig.copyWith(totalBudget: monthlyBudget),
      );
    }

    if (openingBalance != null && openingBalance > 0) {
      await addOrUpdateTransaction(
        TransactionModel(
          id: 'tx-opening-${_uuid.v4().substring(0, 8)}',
          title: 'Opening Balance',
          amount: openingBalance,
          type: 'income',
          categoryId: 'other_income',
          subcategoryId: 'opening_balance',
          date: DateTime.now(),
          paymentMethod: 'Bank Transfer',
          note: 'Initial cash/bank savings',
        ),
      );
    }
    notifyListeners();
  }

  Future<void> updateDisplayName(String name) async {
    if (_profile == null) return;
    _profile = _profile!.copyWith(displayName: name.trim());
    await _supabaseService.saveProfile(_profile!);
    await AuditLogService.instance.log(
      action: 'Display Name Updated',
      category: 'auth',
      details: 'Changed display name to "${name.trim()}"',
    );
    notifyListeners();
  }

  Future<void> updateCurrency(String symbol) async {
    if (_profile == null) return;
    _profile = _profile!.copyWith(currencySymbol: symbol);
    await _supabaseService.saveProfile(_profile!);
    await AuditLogService.instance.log(
      action: 'Currency Changed',
      category: 'auth',
      details: 'Primary currency updated to $symbol',
    );
    notifyListeners();
  }

  Future<void> saveBudgetConfig(BudgetConfigModel config) async {
    _budgetConfig = config;
    await _supabaseService.saveBudgetConfig(config);
    await AuditLogService.instance.log(
      action: 'Budget Config Saved',
      category: 'budget',
      details:
          'Ceiling: $currencySymbol${config.totalBudget.toStringAsFixed(0)} • ${config.categoryBudgets.length} category/sub-cap limits • Reset day ${config.cycleStartDay}',
    );
    notifyListeners();
  }

  // ===========================================================================
  // TRANSACTIONS CRUD
  // ===========================================================================

  Future<void> addOrUpdateTransaction(TransactionModel tx) async {
    final isNew = tx.id.isEmpty;
    final model = isNew
        ? tx.copyWith(
            id: 'tx-${DateTime.now().millisecondsSinceEpoch}-${_uuid.v4().substring(0, 5)}',
          )
        : tx;

    final idx = _transactions.indexWhere((t) => t.id == model.id);
    if (idx >= 0) {
      _transactions[idx] = model;
    } else {
      _transactions.insert(0, model);
    }
    _transactions.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();

    await _supabaseService.cacheTransactions(_transactions);
    if (isAuthenticated) {
      await _supabaseService.saveTransaction(model);
    }
    await AuditLogService.instance.log(
      action: idx >= 0
          ? 'Transaction Updated'
          : (model.isSplit ? 'Split Transaction Added' : 'Transaction Added'),
      category: 'transaction',
      details:
          '${model.title} (${model.isIncome ? '+' : '-'}$currencySymbol${model.amount.toStringAsFixed(0)}) via ${model.paymentMethod}',
    );
  }

  Future<void> deleteTransaction(String id) async {
    final removed = _transactions.where((t) => t.id == id).toList();
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();

    await _supabaseService.cacheTransactions(_transactions);
    if (isAuthenticated) {
      await _supabaseService.deleteTransaction(id);
    }
    if (removed.isNotEmpty) {
      final t = removed.first;
      await AuditLogService.instance.log(
        action: 'Transaction Deleted',
        category: 'transaction',
        details: 'Removed "${t.title}" ($currencySymbol${t.amount.toStringAsFixed(0)})',
      );
    }
  }

  Future<int> importTransactionsBatch(List<TransactionModel> items) async {
    if (items.isEmpty) return 0;
    final existingIds = _transactions.map((t) => t.id).toSet();
    final toInsert = <TransactionModel>[];
    for (final tx in items) {
      if (!existingIds.contains(tx.id)) {
        existingIds.add(tx.id);
        toInsert.add(tx);
      }
    }
    if (toInsert.isEmpty) return 0;

    _transactions.addAll(toInsert);
    _transactions.sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();

    await _supabaseService.cacheTransactions(_transactions);
    if (isAuthenticated) {
      await _supabaseService.saveTransactionsBatch(toInsert);
    }
    return toInsert.length;
  }

  Future<({int transactionsRestored, int categoriesRestored})>
      restoreFromJsonBackup(
    ParsedJsonBackup backup, {
    bool overwriteExisting = false,
  }) async {
    int catCount = 0;
    final customCats = backup.customCategories;
    if (customCats.isNotEmpty) {
      final catMap = <String, CategoryModel>{
        for (final c in _customCategories) c.id: c,
      };
      final newCats = <CategoryModel>[];
      for (final c in customCats) {
        if (overwriteExisting || !catMap.containsKey(c.id)) {
          catMap[c.id] = c;
          newCats.add(c);
          catCount++;
        }
      }
      if (newCats.isNotEmpty) {
        _customCategories = catMap.values.toList();
        await _supabaseService.cacheCategories(_customCategories);
        if (isAuthenticated) {
          await _supabaseService.saveCategoriesBatch(newCats);
        }
      }
    }

    if (backup.budgetConfig != null) {
      await saveBudgetConfig(backup.budgetConfig!);
    }

    final txMap = <String, TransactionModel>{
      for (final t in _transactions) t.id: t,
    };
    final toSave = <TransactionModel>[];
    for (final tx in backup.transactions) {
      if (overwriteExisting || !txMap.containsKey(tx.id)) {
        txMap[tx.id] = tx;
        toSave.add(tx);
      }
    }

    if (toSave.isNotEmpty) {
      _transactions = txMap.values.toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      await _supabaseService.cacheTransactions(_transactions);
      if (isAuthenticated) {
        await _supabaseService.saveTransactionsBatch(toSave);
      }
    }

    notifyListeners();
    return (transactionsRestored: toSave.length, categoriesRestored: catCount);
  }

  // ===========================================================================
  // CATEGORIES & SUBCATEGORIES CRUD
  // ===========================================================================

  Future<void> saveCategory(CategoryModel cat) async {
    final model = cat.id.isEmpty
        ? cat.copyWith(
            id: 'cat_${DateTime.now().millisecondsSinceEpoch}_${_uuid.v4().substring(0, 4)}',
          )
        : cat;

    final idx = _customCategories.indexWhere((c) => c.id == model.id);
    if (idx >= 0) {
      _customCategories[idx] = model;
    } else {
      _customCategories.add(model);
    }
    notifyListeners();

    await _supabaseService.cacheCategories(_customCategories);
    if (isAuthenticated) {
      await _supabaseService.saveCategory(model);
    }
    await AuditLogService.instance.log(
      action: idx >= 0 ? 'Category Updated' : 'Category Created',
      category: 'category',
      details: '${model.isSubcategory ? "Subcategory" : "Category"} "${model.name}" (${model.type})',
    );
  }

  Future<void> deleteCategory(String id) async {
    _customCategories.removeWhere((c) => c.id == id || c.parentId == id);
    notifyListeners();

    await _supabaseService.cacheCategories(_customCategories);
    if (isAuthenticated) {
      await _supabaseService.deleteCategory(id);
    }
    await AuditLogService.instance.log(
      action: 'Category Deleted',
      category: 'category',
      details: 'Deleted custom category ID $id',
    );
  }

  // ===========================================================================
  // FINANCIAL METRICS & BUDGET CYCLE (Payday-aligned)
  // ===========================================================================

  DateTime get currentCycleStart {
    final now = DateTime.now();
    final day = _budgetConfig.cycleStartDay.clamp(1, 28);
    if (now.day >= day) {
      return DateTime(now.year, now.month, day);
    }
    final prevMonth = DateTime(now.year, now.month - 1, 1);
    return DateTime(prevMonth.year, prevMonth.month, day);
  }

  DateTime get currentCycleEnd {
    final start = currentCycleStart;
    final nextMonth = DateTime(start.year, start.month + 1, start.day);
    return nextMonth.subtract(const Duration(days: 1));
  }

  List<TransactionModel> get cycleTransactions {
    final start = currentCycleStart;
    final end = currentCycleEnd.add(const Duration(days: 1));
    return _transactions
        .where((t) => !t.date.isBefore(start) && t.date.isBefore(end))
        .toList();
  }

  double get totalBalance {
    double bal = 0;
    for (final t in _transactions) {
      bal += t.isIncome ? t.amount : -t.amount;
    }
    return bal;
  }

  double get totalIncome => _transactions
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => _transactions
      .where((t) => t.isExpense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get cycleIncome => cycleTransactions
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get cycleExpense => cycleTransactions
      .where((t) => t.isExpense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get cycleNet => cycleIncome - cycleExpense;

  double get savingsRate {
    if (cycleIncome <= 0) return 0;
    return ((cycleIncome - cycleExpense) / cycleIncome * 100).clamp(-100, 100);
  }

  double spendForCategoryInCycle(String categoryId) {
    final childIds = subcategoriesFor(categoryId).map((e) => e.id).toSet();
    double total = 0.0;
    for (final t in cycleTransactions.where((t) => t.isExpense)) {
      if (t.isSplit) {
        for (final s in t.splits) {
          if (s.categoryId == categoryId ||
              s.subcategoryId == categoryId ||
              childIds.contains(s.categoryId)) {
            total += s.amount;
          }
        }
      } else if (t.categoryId == categoryId ||
          t.subcategoryId == categoryId ||
          childIds.contains(t.categoryId)) {
        total += t.amount;
      }
    }
    return total;
  }

  Map<String, double> categorySpendBreakdown({bool cycleOnly = true}) {
    final source = cycleOnly ? cycleTransactions : _transactions;
    final Map<String, double> totals = {};
    for (final tx in source.where((t) => t.isExpense)) {
      if (tx.isSplit) {
        for (final s in tx.splits) {
          final cat = categoryById(s.categoryId);
          final rootId = cat.isSubcategory ? (cat.parentId ?? cat.id) : cat.id;
          totals[rootId] = (totals[rootId] ?? 0) + s.amount;
        }
      } else {
        final cat = categoryById(tx.categoryId);
        final rootId = cat.isSubcategory ? (cat.parentId ?? cat.id) : cat.id;
        totals[rootId] = (totals[rootId] ?? 0) + tx.amount;
      }
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted);
  }

  List<({DateTime month, double income, double expense})> monthlyCashflowSeries(
    int months,
  ) {
    final now = DateTime.now();
    final List<({DateTime month, double income, double expense})> result = [];
    for (int i = months - 1; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      final next = DateTime(m.year, m.month + 1, 1);
      double inc = 0;
      double exp = 0;
      for (final tx in _transactions) {
        if (!tx.date.isBefore(m) && tx.date.isBefore(next)) {
          if (tx.isIncome) {
            inc += tx.amount;
          } else {
            exp += tx.amount;
          }
        }
      }
      result.add((month: m, income: inc, expense: exp));
    }
    return result;
  }

  double get weeklyCashflowVelocity {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return _transactions
        .where((t) => t.isExpense && !t.date.isBefore(cutoff))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get monthlyCashflowVelocity => cycleExpense;

  double get annualCashflowVelocity {
    final cutoff = DateTime.now().subtract(const Duration(days: 365));
    return _transactions
        .where((t) => t.isExpense && !t.date.isBefore(cutoff))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double get todayExpense {
    final now = DateTime.now();
    return _transactions
        .where(
          (t) =>
              t.isExpense &&
              t.date.year == now.year &&
              t.date.month == now.month &&
              t.date.day == now.day,
        )
        .fold<double>(0.0, (sum, t) => sum + t.amount);
  }

  List<({String id, String title, String message, bool isCritical})>
      get budgetNudges {
    final List<({String id, String title, String message, bool isCritical})>
        nudges = [];
    final sym = currencySymbol;
    final totalBudget = _budgetConfig.totalBudget;
    final spent = cycleExpense;

    if (totalBudget > 0) {
      final ratio = spent / totalBudget;
      if (spent > totalBudget) {
        nudges.add((
          id: 'total_over',
          title: 'Monthly Budget Exceeded',
          message:
              'Spent ${AppFormatters.formatCompact(spent, symbol: sym)} of ${AppFormatters.formatCompact(totalBudget, symbol: sym)} (${(ratio * 100).toStringAsFixed(0)}%)',
          isCritical: true,
        ));
      } else if (ratio >= 0.8) {
        nudges.add((
          id: 'total_warn',
          title: 'Monthly Budget at ${(ratio * 100).toStringAsFixed(0)}%',
          message:
              '${AppFormatters.formatCompact(totalBudget - spent, symbol: sym)} remaining this cycle',
          isCritical: false,
        ));
      }

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final daysRem = currentCycleEnd.difference(today).inDays.clamp(1, 31);
      final remainingBeforeToday = totalBudget - (spent - todayExpense);
      final dailySafe =
          remainingBeforeToday > 0 ? remainingBeforeToday / daysRem : 0.0;
      if (todayExpense > 0 && todayExpense > dailySafe) {
        nudges.add((
          id: 'daily_pace',
          title: "Today's Spend Above Pace",
          message:
              '${AppFormatters.formatCompact(todayExpense, symbol: sym)} spent today vs ${AppFormatters.formatCompact(dailySafe, symbol: sym)} daily safe limit',
          isCritical: false,
        ));
      }
    }

    _budgetConfig.categoryBudgets.forEach((catId, limit) {
      if (limit <= 0) return;
      final catSpent = spendForCategoryInCycle(catId);
      final ratio = catSpent / limit;
      if (catSpent > limit) {
        final cat = categoryById(catId);
        nudges.add((
          id: 'cat_over_$catId',
          title: '${cat.name} Over Limit',
          message:
              '${AppFormatters.formatCompact(catSpent, symbol: sym)} spent of ${AppFormatters.formatCompact(limit, symbol: sym)} (${(ratio * 100).toStringAsFixed(0)}%)',
          isCritical: true,
        ));
      } else if (ratio >= 0.8) {
        final cat = categoryById(catId);
        nudges.add((
          id: 'cat_warn_$catId',
          title: '${cat.name} at ${(ratio * 100).toStringAsFixed(0)}%',
          message:
              '${AppFormatters.formatCompact(limit - catSpent, symbol: sym)} left in this ceiling',
          isCritical: false,
        ));
      }
    });

    nudges.sort((a, b) {
      if (a.isCritical == b.isCritical) return 0;
      return a.isCritical ? -1 : 1;
    });
    return nudges;
  }

  // ===========================================================================
  // RECURRING BILLS & SALARY DUE ENGINE
  // ===========================================================================

  static DateTime computeNextDueDate(DateTime from, String frequency) {
    switch (frequency) {
      case 'daily':
        return DateTime(from.year, from.month, from.day + 1, from.hour, from.minute);
      case 'weekly':
        return DateTime(from.year, from.month, from.day + 7, from.hour, from.minute);
      case 'yearly':
        final nextYear = from.year + 1;
        final lastDay = DateTime(nextYear, from.month + 1, 0).day;
        return DateTime(
          nextYear,
          from.month,
          from.day.clamp(1, lastDay),
          from.hour,
          from.minute,
        );
      case 'monthly':
      default:
        final nextMonthFirst = DateTime(from.year, from.month + 1, 1);
        final lastDay = DateTime(nextMonthFirst.year, nextMonthFirst.month + 1, 0).day;
        return DateTime(
          nextMonthFirst.year,
          nextMonthFirst.month,
          from.day.clamp(1, lastDay),
          from.hour,
          from.minute,
        );
    }
  }

  List<({TransactionModel template, DateTime dueDate, String skipKey})>
      get dueRecurringBills {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final horizon = today.add(const Duration(days: 3));

    final Map<String, TransactionModel> latestBySeries = {};
    for (final tx in _transactions.where((t) => t.isRecurring)) {
      final key =
          '${tx.type}|${tx.title.trim().toLowerCase()}|${tx.categoryId}|${tx.amount.toStringAsFixed(2)}';
      final existing = latestBySeries[key];
      if (existing == null || tx.date.isAfter(existing.date)) {
        latestBySeries[key] = tx;
      }
    }

    final List<({TransactionModel template, DateTime dueDate, String skipKey})>
        due = [];
    latestBySeries.forEach((seriesKey, template) {
      final freq = template.recurringFrequency ?? 'monthly';
      final nextDue = computeNextDueDate(template.date, freq);
      final dueDay = DateTime(nextDue.year, nextDue.month, nextDue.day);
      final skipKey =
          '$seriesKey|${dueDay.year}-${dueDay.month}-${dueDay.day}';
      if (!dueDay.isAfter(horizon) && !_skippedRecurringKeys.contains(skipKey)) {
        due.add((template: template, dueDate: nextDue, skipKey: skipKey));
      }
    });

    due.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return due;
  }

  Future<void> confirmRecurringBill(
    ({TransactionModel template, DateTime dueDate, String skipKey}) item,
  ) async {
    final t = item.template;
    final newTx = TransactionModel(
      id: 'tx-rec-${DateTime.now().millisecondsSinceEpoch}-${_uuid.v4().substring(0, 5)}',
      title: t.title,
      amount: t.amount,
      type: t.type,
      categoryId: t.categoryId,
      subcategoryId: t.subcategoryId,
      date: item.dueDate,
      paymentMethod: t.paymentMethod,
      note: t.note,
      merchant: t.merchant,
      isRecurring: true,
      recurringFrequency: t.recurringFrequency ?? 'monthly',
      splits: t.splits,
    );
    await addOrUpdateTransaction(newTx);
  }

  Future<int> confirmAllDueRecurring() async {
    final items = List.of(dueRecurringBills);
    if (items.isEmpty) return 0;
    final newTxs = items.map((item) {
      final t = item.template;
      return TransactionModel(
        id: 'tx-rec-${DateTime.now().millisecondsSinceEpoch}-${_uuid.v4().substring(0, 5)}',
        title: t.title,
        amount: t.amount,
        type: t.type,
        categoryId: t.categoryId,
        subcategoryId: t.subcategoryId,
        date: item.dueDate,
        paymentMethod: t.paymentMethod,
        note: t.note,
        merchant: t.merchant,
        isRecurring: true,
        recurringFrequency: t.recurringFrequency ?? 'monthly',
        splits: t.splits,
      );
    }).toList();
    return importTransactionsBatch(newTxs);
  }

  Future<void> skipRecurringOccurrence(String skipKey) async {
    _skippedRecurringKeys.add(skipKey);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _prefSkippedRecurringKey,
      _skippedRecurringKeys.toList(),
    );
  }

  // ===========================================================================
  // AUTH & ACCOUNT CLEANUP
  // ===========================================================================

  @override
  void notifyListeners() {
    super.notifyListeners();
    _syncAndroidWidget();
  }

  void _syncAndroidWidget() {
    final now = DateTime.now();
    final todaySpendVal = _transactions
        .where(
          (t) =>
              t.isExpense &&
              t.date.year == now.year &&
              t.date.month == now.month &&
              t.date.day == now.day,
        )
        .fold<double>(0.0, (sum, t) => sum + t.amount);

    final totalBudget = _budgetConfig.totalBudget;
    final remainingVal = totalBudget - cycleExpense;
    final isOver = totalBudget > 0 && cycleExpense > totalBudget;

    NativeWidgetService.updateHomeWidget(
      todaySpend: AppFormatters.formatCompact(todaySpendVal, symbol: currencySymbol),
      remainingBudget: totalBudget > 0
          ? AppFormatters.formatCompact(remainingVal.abs(), symbol: currencySymbol)
          : 'Not Set',
      budgetStatus: totalBudget <= 0
          ? 'No Ceiling'
          : isOver
              ? 'Exceeded'
              : 'On Track',
    );
  }

  Future<void> signOut() async {
    await _supabaseService.unsubscribeChannel(_realtimeChannel);
    _realtimeChannel = null;
    _isRealtimeConnected = false;
    await _authService.signOut();
    _isGuestMode = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefGuestKey, false);
    _profile = null;
    _transactions = [];
    _customCategories = [];
    _budgetConfig = const BudgetConfigModel();
    notifyListeners();
  }

  Future<void> deleteAccount({
    required String reason,
    String? feedback,
  }) async {
    await _supabaseService.submitDeletionSurvey(
      reason: reason,
      feedback: feedback,
    );
    await _supabaseService.deleteAccountAndData();
    await signOut();
  }
}
