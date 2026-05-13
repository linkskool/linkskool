import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class PaymentAmountPill extends StatelessWidget {
  final String label;
  final String value;

  const PaymentAmountPill({
    super.key,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.normal400(
              fontSize: 11,
              color: AppColors.text10Light,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.normal700(
              fontSize: 13,
              color: AppColors.backgroundDark,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
