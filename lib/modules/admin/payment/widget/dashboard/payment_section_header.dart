import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class PaymentSectionHeader extends StatelessWidget {
  final String title;

  const PaymentSectionHeader({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTextStyles.normal700(
        fontSize: 18,
        color: AppColors.backgroundDark,
      ),
    );
  }
}
