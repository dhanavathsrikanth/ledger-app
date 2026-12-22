package com.ledgerfinance.ledger

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.ledgerfinance.app/native"
    private var methodChannel: MethodChannel? = null
    private var pendingShortcut: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingShortcut = extractShortcut(intent)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialShortcut" -> {
                    val value = pendingShortcut
                    pendingShortcut = null
                    result.success(value)
                }
                "updateHomeWidget" -> {
                    val todaySpend = call.argument<String>("todaySpend") ?: "₹0"
                    val remaining = call.argument<String>("remainingBudget") ?: "Not Set"
                    val status = call.argument<String>("budgetStatus") ?: "On Track"

                    val prefs = getSharedPreferences(LedgerWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
                    prefs.edit()
                        .putString("todaySpend", todaySpend)
                        .putString("remainingBudget", remaining)
                        .putString("budgetStatus", status)
                        .apply()

                    val manager = AppWidgetManager.getInstance(this)
                    val ids = manager.getAppWidgetIds(
                        ComponentName(this, LedgerWidgetProvider::class.java)
                    )
                    if (ids.isNotEmpty()) {
                        val updateIntent = Intent(this, LedgerWidgetProvider::class.java).apply {
                            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                        }
                        sendBroadcast(updateIntent)
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val shortcut = extractShortcut(intent)
        if (shortcut != null) {
            pendingShortcut = shortcut
            methodChannel?.invokeMethod("onShortcut", shortcut)
        }
    }

    private fun extractShortcut(intent: Intent?): String? {
        return when (intent?.action) {
            "com.ledgerfinance.app.SHORTCUT_ADD_EXPENSE" -> "add_expense"
            "com.ledgerfinance.app.SHORTCUT_SCAN_RECEIPT" -> "scan_receipt"
            else -> null
        }
    }
}
