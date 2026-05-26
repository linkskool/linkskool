import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';
import 'package:linkschool/modules/portal/model/admin/payment_dashboard_transaction_model.dart';

class PaymentTransactionItem extends StatelessWidget {
  static final NumberFormat _moneyFormat = NumberFormat('#,##0.00');

  final Transaction transaction;
  final VoidCallback onTap;

  const PaymentTransactionItem({
    super.key,
    required this.transaction,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.amount >= 0;
    final amountColor =
        isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          splashColor: AppColors.eLearningBtnColor1.withValues(alpha: 0.10),
          highlightColor: AppColors.eLearningBtnColor1.withValues(alpha: 0.04),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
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
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/e_learning/receipt_list_icon.svg',
                      width: 21,
                      height: 21,
                      colorFilter: const ColorFilter.mode(
                        AppColors.eLearningBtnColor1,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.name.isEmpty
                            ? 'Unnamed transaction'
                            : transaction.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.normal700(
                          fontSize: 14,
                          color: AppColors.backgroundDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          transaction.date,
                          transaction.levelName,
                        ].where((item) => item.isNotEmpty).join(' • '),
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
                      isIncome ? '+' : '-',
                      style: AppTextStyles.normal700(
                        fontSize: 14,
                        color: amountColor,
                      ),
                    ),
                    const SizedBox(width: 2),
                    NairaSvgIcon(
                      color: amountColor,
                      width: 12,
                      height: 12,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      _moneyFormat.format(transaction.amount.abs()),
                      style: AppTextStyles.normal700(
                        fontSize: 14,
                        color: amountColor,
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
