import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class EmptyTransactionsCard extends StatelessWidget {
  const EmptyTransactionsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 34,
            color: AppColors.text10Light.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 10),
          Text(
            'No transactions yet',
            style: AppTextStyles.normal600(
              fontSize: 15,
              color: AppColors.backgroundDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Recent payment activity will show here.',
            textAlign: TextAlign.center,
            style: AppTextStyles.normal400(
              fontSize: 12,
              color: AppColors.text10Light,
            ),
          ),
        ],
      ),
    );
  }
}
