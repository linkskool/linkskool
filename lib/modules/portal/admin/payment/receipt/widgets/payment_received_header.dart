import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class PaymentReceivedHeader extends StatelessWidget {
  final String levelName;
  final String className;
  final PaymentPaidInvoiceStats stats;
  final VoidCallback onChangeClass;

  const PaymentReceivedHeader({
    super.key,
    required this.levelName,
    required this.className,
    required this.stats,
    required this.onChangeClass,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onChangeClass,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5EAF3)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.class_outlined,
                  color: AppColors.eLearningBtnColor1,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$levelName / $className',
                    style: AppTextStyles.normal600(
                      fontSize: 14,
                      color: AppColors.backgroundDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.text10Light,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                title: 'Total received',
                value: formatPaymentAmount(stats.totalAmount),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                title: 'Students',
                value: stats.count.toString(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;

  const _SummaryCard({
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.normal500(
              fontSize: 12,
              color: AppColors.text10Light,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.normal700(
              fontSize: 18,
              color: AppColors.backgroundDark,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
