import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/currencies.dart';
import '../../providers/ledger_provider.dart';

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  final _openingBalanceCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();
  String _selectedSymbol = '₹';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<LedgerProvider>();
    _nameCtrl = TextEditingController(text: provider.displayName);
    _selectedSymbol = provider.currencySymbol;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _openingBalanceCtrl.dispose();
    _budgetCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await context.read<LedgerProvider>().completeProfileSetup(
          displayName: _nameCtrl.text,
          currencySymbol: _selectedSymbol,
          openingBalance: double.tryParse(_openingBalanceCtrl.text.trim()),
          monthlyBudget: double.tryParse(_budgetCtrl.text.trim()),
        );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Personalize Your Vault')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Almost ready',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Set your display name, primary currency, and optional starting balances.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.textTheme.bodyMedium?.color
                        ?.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Display Name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedSymbol,
                  decoration: const InputDecoration(
                    labelText: 'Primary Currency',
                    prefixIcon: Icon(Icons.currency_exchange_rounded),
                  ),
                  items: AppCurrencies.all
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.symbol,
                          child: Text('${c.flag}  ${c.code} (${c.symbol.trim()}) — ${c.name}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedSymbol = v);
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  'Record your current cash/bank savings as opening balance:',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _openingBalanceCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Opening Balance (Optional)',
                    prefixText: '$_selectedSymbol ',
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _budgetCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Monthly Budget Ceiling (Optional)',
                    prefixText: '$_selectedSymbol ',
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Enter Ledger'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
