import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class ReceiptEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const ReceiptEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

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
            icon,
            size: 34,
            color: AppColors.text10Light.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.normal600(
              fontSize: 15,
              color: AppColors.backgroundDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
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
