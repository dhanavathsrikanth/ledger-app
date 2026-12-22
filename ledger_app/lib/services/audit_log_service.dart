import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class ActivityLogEntry {
  final String id;
  final String action;
  final String category; // auth | transaction | budget | category | security | export
  final String details;
  final DateTime createdAt;

  const ActivityLogEntry({
    required this.id,
    required this.action,
    required this.category,
    required this.details,
    required this.createdAt,
  });

  factory ActivityLogEntry.fromJson(Map<String, dynamic> json) {
    return ActivityLogEntry(
      id: json['id']?.toString() ?? '',
      action: json['action']?.toString() ?? 'Action',
      category: json['category']?.toString() ?? 'system',
      details: json['details']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson({String? userId}) {
    return {
      'id': id,
      if (userId != null) 'user_id': userId,
      'action': action,
      'category': category,
      'details': details,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class AuditLogService {
  AuditLogService._();
  static final AuditLogService instance = AuditLogService._();

  static const _cacheKey = 'ledger_activity_logs_v1';
  static const _maxLocalLogs = 250;
  final Uuid _uuid = const Uuid();

  SupabaseClient? get _safeClient {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<void> log({
    required String action,
    required String category,
    required String details,
  }) async {
    final entry = ActivityLogEntry(
      id: 'log-${DateTime.now().millisecondsSinceEpoch}-${_uuid.v4().substring(0, 5)}',
      action: action,
      category: category,
      details: details,
      createdAt: DateTime.now(),
    );

    final existing = await loadLocalLogs();
    final updated = [entry, ...existing].take(_maxLocalLogs).toList();
    await _saveLocalLogs(updated);

    final client = _safeClient;
    final uid = client?.auth.currentUser?.id;
    if (client != null && uid != null) {
      try {
        await client.from('activity_logs').insert(entry.toJson(userId: uid));
      } catch (_) {}
    }
  }

  Future<List<ActivityLogEntry>> fetchLogs() async {
    final client = _safeClient;
    final uid = client?.auth.currentUser?.id;
    if (client != null && uid != null) {
      try {
        final rows = await client
            .from('activity_logs')
            .select()
            .eq('user_id', uid)
            .order('created_at', ascending: false)
            .limit(_maxLocalLogs);
        final list = (rows as List)
            .map((e) => ActivityLogEntry.fromJson(e as Map<String, dynamic>))
            .toList();
        await _saveLocalLogs(list);
        return list;
      } catch (_) {}
    }
    return loadLocalLogs();
  }

  Future<List<ActivityLogEntry>> loadLocalLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => ActivityLogEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveLocalLogs(List<ActivityLogEntry> logs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _cacheKey,
      jsonEncode(logs.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);

    final client = _safeClient;
    final uid = client?.auth.currentUser?.id;
    if (client != null && uid != null) {
      try {
        await client.from('activity_logs').delete().eq('user_id', uid);
      } catch (_) {}
    }
  }
}
