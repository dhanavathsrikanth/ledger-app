import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/payment_methods.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import 'category_icon_widget.dart';

class TransactionCard extends StatelessWidget {
  final TransactionModel transaction;
  final CategoryModel category;
  final CategoryModel? subcategory;
  final String currencySymbol;
  final bool showDate;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const TransactionCard({
    super.key,
    required this.transaction,
    required this.category,
    this.subcategory,
    required this.currencySymbol,
    this.showDate = true,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = transaction.isIncome;
    final amountColor = isIncome ? AppColors.income : AppColors.expense;
    final prefix = isIncome ? '+' : '-';

    final displayCat = subcategory ?? category;
    final timeStr = DateFormat('h:mm a').format(transaction.date);
    final dateStr = AppFormatters.formatRelativeDate(transaction.date);
    final hasNote = transaction.note != null && transaction.note!.trim().isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CategoryIconWidget(
                iconName: displayCat.iconName,
                colorHex: displayCat.colorHex,
                containerSize: 44,
                size: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title + Recurring + Note indicator
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            transaction.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (transaction.isSplit)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.secondary.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Split (${transaction.splits.length})',
                              style: const TextStyle(
                                color: AppColors.secondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (transaction.isRecurring)
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Icon(
                              Icons.autorenew_rounded,
                              size: 14,
                              color: AppColors.accent,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),

                    // Category › Subcategory (or Split summary)
                    Text(
                      transaction.isSplit
                          ? 'Split across ${transaction.splits.length} items'
                          : (subcategory != null
                              ? '${category.name} › ${subcategory!.name}'
                              : category.name),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.74),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),

                    // Payment Mode Pill + Optional Note Snippet
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: PaymentMethods.color(transaction.paymentMethod)
                                .withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: PaymentMethods.color(
                                      transaction.paymentMethod)
                                  .withValues(alpha: 0.28),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PaymentMethodIcon(
                                method: transaction.paymentMethod,
                                size: 11,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                transaction.paymentMethod,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textTheme.bodySmall?.color
                                      ?.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (hasNote) ...[
                          const SizedBox(width: 6),
                          Icon(
                            Icons.notes_rounded,
                            size: 12,
                            color: theme.textTheme.bodySmall?.color
                                ?.withValues(alpha: 0.55),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              transaction.note!.trim(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.textTheme.bodySmall?.color
                                    ?.withValues(alpha: 0.6),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Amount + Date/Time Column
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$prefix${AppFormatters.formatCurrency(transaction.amount, symbol: currencySymbol)}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: amountColor,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 11,
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.52),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        showDate ? '$dateStr • $timeStr' : timeStr,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          color: theme.textTheme.bodySmall?.color
                              ?.withValues(alpha: 0.62),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
