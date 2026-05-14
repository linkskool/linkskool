import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class PaymentDashboardHeader extends StatelessWidget {
  final VoidCallback onSettingsTap;

  const PaymentDashboardHeader({
    super.key,
    required this.onSettingsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Revenue',
                  style: AppTextStyles.normal700(
                    fontSize: 24,
                    color: AppColors.backgroundDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Payment overview',
                  style: AppTextStyles.normal500(
                    fontSize: 13,
                    color: AppColors.text10Light,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onSettingsTap,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE6EAF2)),
                ),
                child: const Icon(
                  Icons.settings_rounded,
                  size: 21,
                  color: AppColors.eLearningBtnColor1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
