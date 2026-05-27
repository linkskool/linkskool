import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/expenditure_report_models.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/widgets/expenditure_empty_state.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/widgets/expenditure_transaction_tile.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class ExpenditureHistorySection extends StatelessWidget {
  final List<ExpenditureTransaction> transactions;
  final VoidCallback onSeeAll;
  final ValueChanged<ExpenditureTransaction> onTransactionTap;

  const ExpenditureHistorySection({
    super.key,
    required this.transactions,
    required this.onSeeAll,
    required this.onTransactionTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = _historyItems(transactions);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Recent expenses',
                style: AppTextStyles.normal700(
                  fontSize: 16,
                  color: AppColors.backgroundDark,
                ),
              ),
            ),
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.eLearningBtnColor1,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'See all',
                style: AppTextStyles.normal600(
                  fontSize: 13,
                  color: AppColors.eLearningBtnColor1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          const ExpenditureEmptyState(
            icon: Icons.receipt_long_rounded,
            title: 'No expenses recorded',
            message: 'Recorded expenditure activity will show here.',
          )
        else
          ...items.take(10).map(
                (item) => ExpenditureTransactionTile(
                  title: item.title,
                  subtitle: item.subtitle,
                  amount: item.amount,
                  isAggregated: item.transaction.isAggregated,
                  onTap: item.transaction.isAggregated
                      ? null
                      : () => onTransactionTap(item.transaction),
                ),
              ),
      ],
    );
  }

  List<_ExpenditureHistoryItem> _historyItems(
    List<ExpenditureTransaction> source,
  ) {
    if (source.isEmpty) return [];

    return source.take(10).map((transaction) {
      if (transaction.isAggregated) {
        return _ExpenditureHistoryItem(
          title: transaction.name,
          subtitle: _aggregateSubtitle(transaction),
          amount: transaction.totalAmount ?? 0,
          transaction: transaction,
        );
      }

      return _ExpenditureHistoryItem(
        title: transaction.name,
        subtitle: [
          transaction.date,
          transaction.accountName,
          transaction.description,
        ].where((item) => item != null && item.isNotEmpty).join(' • '),
        amount: transaction.amount,
        transaction: transaction,
      );
    }).toList();
  }

  String _aggregateSubtitle(ExpenditureTransaction transaction) {
    final parts = <String>[];
    if (transaction.totalTransactions != null) {
      parts.add('${transaction.totalTransactions} expenses');
    }
    if (transaction.uniqueVendors != null) {
      parts.add('${transaction.uniqueVendors} vendors');
    }
    return parts.join(' • ');
  }
}

class _ExpenditureHistoryItem {
  final String title;
  final String subtitle;
  final double amount;
  final ExpenditureTransaction transaction;

  const _ExpenditureHistoryItem({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.transaction,
  });
}
