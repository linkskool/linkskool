import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/receipt_empty_state.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/receipt_transaction_tile.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class ReceiptHistorySection extends StatelessWidget {
  final List<PaymentIncomeTransaction> transactions;
  final VoidCallback onSeeAll;

  const ReceiptHistorySection({
    super.key,
    required this.transactions,
    required this.onSeeAll,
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
                'Recent payments',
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
          const ReceiptEmptyState(
            icon: Icons.receipt_long_rounded,
            title: 'No received payments',
            message: 'Received payment activity will show here.',
          )
        else
          ...items.take(10).map(
                (item) => ReceiptTransactionTile(
                  title: item.title,
                  subtitle: item.subtitle,
                  amount: item.amount,
                  isAggregated: item.isAggregated,
                ),
              ),
      ],
    );
  }

  List<_ReceiptHistoryItem> _historyItems(
      List<PaymentIncomeTransaction> source) {
    if (source.isEmpty) return [];

    final visibleTransactions = source.take(10).toList();
    if (visibleTransactions.first.isAggregated) {
      return visibleTransactions
          .map(
            (transaction) => _ReceiptHistoryItem(
              title: transaction.name,
              subtitle: _aggregateSubtitle(transaction),
              amount: transaction.totalAmount ?? 0,
              isAggregated: true,
            ),
          )
          .toList();
    }

    return visibleTransactions
        .map(
          (transaction) => _ReceiptHistoryItem(
            title: transaction.name,
            subtitle: [
              transaction.date,
              transaction.levelName,
              transaction.className,
            ].where((item) => item != null && item.isNotEmpty).join(' • '),
            amount: transaction.amount ?? 0,
            isAggregated: false,
          ),
        )
        .toList();
  }

  String _aggregateSubtitle(PaymentIncomeTransaction transaction) {
    final parts = <String>[];
    if (transaction.totalTransactions != null) {
      parts.add('${transaction.totalTransactions} payments');
    }
    if (transaction.uniqueStudents != null) {
      parts.add('${transaction.uniqueStudents} students');
    }
    return parts.join(' • ');
  }
}

class _ReceiptHistoryItem {
  final String title;
  final String subtitle;
  final double amount;
  final bool isAggregated;

  const _ReceiptHistoryItem({
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isAggregated,
  });
}
