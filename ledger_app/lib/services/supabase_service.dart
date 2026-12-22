import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/profile_model.dart';
import '../models/transaction_model.dart';

class SupabaseService {
  SupabaseClient? get _safeClient {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  SupabaseClient get _client => Supabase.instance.client;

  static const _cacheTxKey = 'ledger_cache_transactions';
  static const _cacheCatKey = 'ledger_cache_categories';
  static const _cacheBudgetKey = 'ledger_cache_budget';
  static const _cacheProfileKey = 'ledger_cache_profile';

  String? get currentUserId => _safeClient?.auth.currentUser?.id;

  // ===========================================================================
  // PROFILE
  // ===========================================================================

  Future<UserProfileModel?> fetchProfile({String? userId}) async {
    final uid = userId ?? currentUserId;
    if (uid == null) return loadCachedProfile();
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();
      if (data == null) return null;
      final profile = UserProfileModel.fromJson(data);
      await cacheProfile(profile);
      return profile;
    } catch (_) {
      return loadCachedProfile();
    }
  }

  Future<UserProfileModel> ensureProfile({
    required String userId,
    String? email,
    String? displayName,
    String currencySymbol = '₹',
  }) async {
    final existing = await fetchProfile(userId: userId);
    if (existing != null) return existing;

    final profile = UserProfileModel(
      id: userId,
      email: email,
      displayName:
          displayName ?? (email != null ? email.split('@').first : 'Ledger User'),
      currencySymbol: currencySymbol,
      isCompleted: false,
    );
    await saveProfile(profile);
    return profile;
  }

  Future<void> saveProfile(UserProfileModel profile) async {
    await cacheProfile(profile);
    final uid = currentUserId;
    if (uid == null) return;
    await _client.from('profiles').upsert({
      ...profile.toJson(),
      'id': uid,
    });
  }

  Future<void> cacheProfile(UserProfileModel profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheProfileKey, jsonEncode(profile.toJson()));
  }

  Future<UserProfileModel?> loadCachedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheProfileKey);
    if (raw == null) return null;
    try {
      return UserProfileModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ===========================================================================
  // TRANSACTIONS
  // ===========================================================================

  Future<List<TransactionModel>> fetchTransactions() async {
    final uid = currentUserId;
    if (uid == null) return loadCachedTransactions();
    try {
      final rows = await _client
          .from('transactions')
          .select()
          .eq('user_id', uid)
          .order('date', ascending: false)
          .order('created_at', ascending: false);
      final list = (rows as List)
          .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
          .toList();
      await cacheTransactions(list);
      return list;
    } catch (_) {
      return loadCachedTransactions();
    }
  }

  Future<void> saveTransaction(TransactionModel tx) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client.from('transactions').upsert(tx.toJson(overrideUserId: uid));
  }

  Future<void> saveTransactionsBatch(List<TransactionModel> txs) async {
    final uid = currentUserId;
    if (uid == null || txs.isEmpty) return;
    const chunkSize = 200;
    for (int i = 0; i < txs.length; i += chunkSize) {
      final chunk = txs.sublist(
        i,
        i + chunkSize > txs.length ? txs.length : i + chunkSize,
      );
      await _client
          .from('transactions')
          .upsert(chunk.map((t) => t.toJson(overrideUserId: uid)).toList());
    }
  }

  Future<void> deleteTransaction(String id) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client
        .from('transactions')
        .delete()
        .eq('id', id)
        .eq('user_id', uid);
  }

  Future<void> cacheTransactions(List<TransactionModel> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cacheTxKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<TransactionModel>> loadCachedTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheTxKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ===========================================================================
  // CATEGORIES (Top-level + Subcategories)
  // ===========================================================================

  Future<List<CategoryModel>> fetchCategories() async {
    final client = _safeClient;
    if (client == null) return loadCachedCategories();
    final uid = currentUserId;
    try {
      final query = client.from('categories').select();
      final rows = await (uid != null
              ? query.or('user_id.is.null,user_id.eq.$uid')
              : query.isFilter('user_id', null))
          .order('sort_order', ascending: true);
      final list = (rows as List)
          .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
      await cacheCategories(list);
      return list;
    } catch (_) {
      return loadCachedCategories();
    }
  }

  Future<void> saveCategory(CategoryModel cat) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client.from('categories').upsert(cat.toJson(overrideUserId: uid));
  }

  Future<void> saveCategoriesBatch(List<CategoryModel> cats) async {
    final uid = currentUserId;
    if (uid == null || cats.isEmpty) return;
    final payload = cats.map((c) => c.toJson(overrideUserId: uid)).toList();
    await _client.from('categories').upsert(payload);
  }

  Future<void> deleteCategory(String id) async {
    final uid = currentUserId;
    if (uid == null) return;
    await _client
        .from('categories')
        .delete()
        .eq('parent_id', id)
        .eq('user_id', uid);
    await _client
        .from('categories')
        .delete()
        .eq('id', id)
        .eq('user_id', uid);
  }

  Future<void> cacheCategories(List<CategoryModel> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cacheCatKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<CategoryModel>> loadCachedCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheCatKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ===========================================================================
  // BUDGETS
  // ===========================================================================

  Future<BudgetConfigModel?> fetchBudget() async {
    final uid = currentUserId;
    if (uid == null) return loadCachedBudget();
    try {
      final data = await _client
          .from('budget_configs')
          .select()
          .eq('user_id', uid)
          .maybeSingle();
      if (data == null) return null;
      final budget = BudgetConfigModel.fromJson(data);
      await cacheBudget(budget);
      return budget;
    } catch (_) {
      return loadCachedBudget();
    }
  }

  Future<void> saveBudgetConfig(BudgetConfigModel config) async {
    await cacheBudget(config);
    final uid = currentUserId;
    if (uid == null) return;
    await _client.from('budget_configs').upsert(
          config.toJson(overrideUserId: uid),
          onConflict: 'user_id',
        );
  }

  Future<void> cacheBudget(BudgetConfigModel config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheBudgetKey, jsonEncode(config.toJson()));
  }

  Future<BudgetConfigModel?> loadCachedBudget() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheBudgetKey);
    if (raw == null) return null;
    try {
      return BudgetConfigModel.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ===========================================================================
  // ACCOUNT DELETION & SURVEY
  // ===========================================================================

  Future<void> submitDeletionSurvey({
    required String reason,
    String? feedback,
  }) async {
    try {
      await _client.from('deletion_surveys').insert({
        'reason': reason,
        'feedback': feedback,
      });
    } catch (_) {}
  }

  Future<void> deleteAccountAndData() async {
    final uid = currentUserId;
    if (uid != null) {
      await _client.rpc('delete_user_account');
    }
    await clearLocalCache();
  }

  Future<void> clearLocalCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheTxKey);
    await prefs.remove(_cacheCatKey);
    await prefs.remove(_cacheBudgetKey);
    await prefs.remove(_cacheProfileKey);
  }

  // ===========================================================================
  // SUPABASE REALTIME SUBSCRIPTIONS
  // ===========================================================================

  RealtimeChannel? subscribeToVaultChanges({
    required String userId,
    required VoidCallback onTransactionsChanged,
    required VoidCallback onCategoriesChanged,
    required VoidCallback onBudgetChanged,
    required VoidCallback onProfileChanged,
    void Function(RealtimeSubscribeStatus status)? onStatusChanged,
  }) {
    final client = _safeClient;
    if (client == null) return null;

    final channel = client.channel('ledger-vault-$userId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'transactions',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) => onTransactionsChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'categories',
          callback: (_) => onCategoriesChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'budget_configs',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: userId,
          ),
          callback: (_) => onBudgetChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'profiles',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: userId,
          ),
          callback: (_) => onProfileChanged(),
        )
        .subscribe((status, _) {
      onStatusChanged?.call(status);
    });

    return channel;
  }

  Future<void> unsubscribeChannel(RealtimeChannel? channel) async {
    final client = _safeClient;
    if (client == null || channel == null) return;
    await client.removeChannel(channel);
  }
}
