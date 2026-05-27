import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';

class ReceiptTransactionTile extends StatelessWidget {
  static final NumberFormat _moneyFormat = NumberFormat('#,##0.00');

  final String title;
  final String? subtitle;
  final double amount;
  final bool isAggregated;

  const ReceiptTransactionTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.amount,
    required this.isAggregated,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.eLearningBtnColor1.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              isAggregated
                  ? Icons.bar_chart_rounded
                  : Icons.receipt_long_rounded,
              size: 21,
              color: AppColors.eLearningBtnColor1,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isEmpty ? 'Unnamed payment' : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.normal700(
                    fontSize: 14,
                    color: AppColors.backgroundDark,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.normal500(
                      fontSize: 12,
                      color: AppColors.text10Light,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NairaSvgIcon(
                color: Color(0xFF16A34A),
                width: 12,
                height: 12,
              ),
              const SizedBox(width: 2),
              Text(
                _moneyFormat.format(amount),
                style: AppTextStyles.normal700(
                  fontSize: 14,
                  color: const Color(0xFF16A34A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
