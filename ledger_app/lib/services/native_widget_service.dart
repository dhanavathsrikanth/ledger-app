import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NativeWidgetService {
  NativeWidgetService._();

  static const MethodChannel _channel =
      MethodChannel('com.ledgerfinance.app/native');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static void listenForShortcuts(void Function(String shortcut) onShortcut) {
    if (!_isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onShortcut' && call.arguments is String) {
        onShortcut(call.arguments as String);
      }
    });
  }

  static Future<String?> getInitialShortcut() async {
    if (!_isAndroid) return null;
    try {
      return await _channel.invokeMethod<String>('getInitialShortcut');
    } catch (_) {
      return null;
    }
  }

  static Future<void> updateHomeWidget({
    required String todaySpend,
    required String remainingBudget,
    required String budgetStatus,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod('updateHomeWidget', {
        'todaySpend': todaySpend,
        'remainingBudget': remainingBudget,
        'budgetStatus': budgetStatus,
      });
    } catch (_) {}
  }
}
