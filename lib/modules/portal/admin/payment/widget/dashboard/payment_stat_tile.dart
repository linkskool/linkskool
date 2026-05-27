import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/dashboard/payment_amount_text.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class PaymentStatTile extends StatelessWidget {
  final String title;
  final double value;
  final Color color;
  final IconData icon;
  final bool hideAmount;
  final VoidCallback onTap;

  const PaymentStatTile({
    super.key,
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
    required this.hideAmount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 102),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EDF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 17, color: color),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.text10Light.withValues(alpha: 0.6),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: AppTextStyles.normal500(
                  fontSize: 12,
                  color: AppColors.text10Light,
                ),
              ),
              const SizedBox(height: 5),
              PaymentAmountText(
                value: value,
                color: AppColors.backgroundDark,
                fontSize: 18,
                iconSize: 13,
                hideAmount: hideAmount,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
