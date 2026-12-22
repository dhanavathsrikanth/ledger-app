import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/currencies.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../providers/ledger_provider.dart';

class CurrencySelectionScreen extends StatelessWidget {
  const CurrencySelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LedgerProvider>();
    final current = provider.currencySymbol;

    return Scaffold(
      appBar: AppBar(title: const Text('Select Currency')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: AppCurrencies.all.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, idx) {
          final c = AppCurrencies.all[idx];
          final selected = c.symbol.trim() == current.trim();
          return Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
              title: Text(
                '${c.code} — ${c.name}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('Symbol: ${c.symbol.trim()}'),
              trailing: selected
                  ? const Icon(Icons.check_circle_rounded,
                      color: AppColors.primary)
                  : null,
              onTap: () async {
                await provider.updateCurrency(c.symbol);
                if (context.mounted) {
                  Navigator.pop(context);
                  AppFeedback.showSuccess(
                    context,
                    'Currency changed to ${c.code}',
                  );
                }
              },
            ),
          );
        },
      ),
    );
  }
}
