import 'package:flutter/material.dart';

class PaymentMethods {
  PaymentMethods._();

  static const List<String> all = [
    'UPI',
    'Credit Card',
    'Debit Card',
    'Bank Transfer',
    'Net Banking',
    'Cash',
    'Wallet',
  ];

  static String label(String method) {
    switch (method) {
      case 'UPI':
        return 'UPI (GPay / PhonePe / Paytm)';
      case 'Credit Card':
        return 'Credit Card';
      case 'Debit Card':
        return 'Debit Card';
      case 'Bank Transfer':
        return 'Bank Transfer (IMPS / NEFT)';
      case 'Net Banking':
        return 'Net Banking';
      case 'Cash':
        return 'Physical Cash';
      case 'Wallet':
        return 'Digital Wallet';
      default:
        return method;
    }
  }

  static IconData icon(String method) {
    switch (method) {
      case 'UPI':
        return Icons.qr_code_2_rounded;
      case 'Credit Card':
        return Icons.credit_card_rounded;
      case 'Debit Card':
        return Icons.payment_rounded;
      case 'Bank Transfer':
        return Icons.account_balance_rounded;
      case 'Net Banking':
        return Icons.language_rounded;
      case 'Cash':
        return Icons.payments_rounded;
      case 'Wallet':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.payment_rounded;
    }
  }

  static Color color(String method) {
    switch (method) {
      case 'UPI':
        return const Color(0xFF06B6D4); // Cyan / UPI teal
      case 'Credit Card':
        return const Color(0xFFF59E0B); // Amber / Gold card
      case 'Debit Card':
        return const Color(0xFF3B82F6); // Blue card
      case 'Bank Transfer':
        return const Color(0xFF6366F1); // Indigo bank
      case 'Net Banking':
        return const Color(0xFF0EA5E9); // Sky web
      case 'Cash':
        return const Color(0xFF22C55E); // Emerald banknote
      case 'Wallet':
        return const Color(0xFF8B5CF6); // Violet wallet
      default:
        return const Color(0xFF64748B);
    }
  }
}

class PaymentMethodIcon extends StatelessWidget {
  final String method;
  final double size;

  const PaymentMethodIcon({
    super.key,
    required this.method,
    this.size = 14,
  });

  @override
  Widget build(BuildContext context) {
    final c = PaymentMethods.color(method);
    if (method == 'UPI') {
      return Image.asset(
        'assets/images/upi_logo.png',
        height: size + 2,
        fit: BoxFit.contain,
      );
    }
    if (method == 'Credit Card') {
      return SizedBox(
        width: size + 6,
        height: size + 2,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Container(
              width: size * 0.72,
              height: size * 0.72,
              decoration: const BoxDecoration(
                color: Color(0xFFEB001B),
                shape: BoxShape.circle,
              ),
            ),
            Positioned(
              left: size * 0.42,
              child: Container(
                width: size * 0.72,
                height: size * 0.72,
                decoration: BoxDecoration(
                  color: const Color(0xFFF79E1B).withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Icon(PaymentMethods.icon(method), size: size, color: c);
  }
}
