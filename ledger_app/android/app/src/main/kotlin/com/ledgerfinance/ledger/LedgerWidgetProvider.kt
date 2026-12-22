package com.ledgerfinance.ledger

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class LedgerWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val todaySpend = prefs.getString("todaySpend", "₹0") ?: "₹0"
        val remaining = prefs.getString("remainingBudget", "Not Set") ?: "Not Set"
        val status = prefs.getString("budgetStatus", "On Track") ?: "On Track"

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.ledger_home_widget)
            views.setTextViewText(R.id.widget_today_spend, todaySpend)
            views.setTextViewText(R.id.widget_remaining, remaining)
            views.setTextViewText(R.id.widget_status, status)

            val launchIntent = Intent(context, MainActivity::class.java)
            val openPending = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPending)

            val addIntent = Intent(context, MainActivity::class.java).apply {
                action = "com.ledgerfinance.app.SHORTCUT_ADD_EXPENSE"
            }
            val addPending = PendingIntent.getActivity(
                context,
                1,
                addIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_add_btn, addPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    companion object {
        const val PREFS_NAME = "LedgerWidgetPrefs"
    }
}
