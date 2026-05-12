import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';

class ExpenditureTransactionTile extends StatelessWidget {
  static final NumberFormat _moneyFormat = NumberFormat('#,##0.00');

  final String title;
  final String subtitle;
  final double amount;
  final bool isAggregated;
  final VoidCallback? onTap;

  const ExpenditureTransactionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isAggregated,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE8EDF5)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isAggregated
                        ? Icons.inventory_2_rounded
                        : Icons.arrow_upward_rounded,
                    color: const Color(0xFFDC2626),
                    size: 19,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.normal700(
                          fontSize: 14,
                          color: AppColors.backgroundDark,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle.isEmpty ? 'No details provided' : subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.normal500(
                          fontSize: 12,
                          color: AppColors.text10Light,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '-',
                      style: AppTextStyles.normal700(
                        fontSize: 14,
                        color: const Color(0xFFDC2626),
                      ),
                    ),
                    const NairaSvgIcon(
                      width: 13,
                      height: 13,
                      color: Color(0xFFDC2626),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      _moneyFormat.format(amount),
                      style: AppTextStyles.normal700(
                        fontSize: 14,
                        color: const Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
