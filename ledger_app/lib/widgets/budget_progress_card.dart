import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/category_model.dart';
import 'category_icon_widget.dart';

class BudgetProgressCard extends StatelessWidget {
  final CategoryModel category;
  final double spent;
  final double limit;
  final String currencySymbol;
  final VoidCallback? onTap;

  const BudgetProgressCard({
    super.key,
    required this.category,
    required this.spent,
    required this.limit,
    required this.currencySymbol,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = limit > 0 ? (spent / limit).clamp(0.0, 1.5) : 0.0;
    final progress = ratio.clamp(0.0, 1.0);
    final isOver = limit > 0 && spent > limit;
    final isWarning = !isOver && ratio >= 0.8;

    final statusColor = isOver
        ? AppColors.danger
        : isWarning
            ? AppColors.warning
            : AppColors.fromHex(category.colorHex);

    final remaining = limit - spent;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CategoryIconWidget(
                    iconName: category.iconName,
                    colorHex: category.colorHex,
                    containerSize: 40,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isOver
                              ? 'Over by ${AppFormatters.formatCurrency(remaining.abs(), symbol: currencySymbol)}'
                              : '${AppFormatters.formatCurrency(remaining, symbol: currencySymbol)} left',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isOver
                                ? AppColors.danger
                                : theme.textTheme.bodySmall?.color
                                    ?.withValues(alpha: 0.7),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppFormatters.formatCurrency(spent, symbol: currencySymbol),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isOver ? AppColors.danger : null,
                        ),
                      ),
                      Text(
                        'of ${AppFormatters.formatCurrency(limit, symbol: currencySymbol)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color
                              ?.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: statusColor.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
