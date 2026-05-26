import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/dashboard/payment_amount_text.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_dashboard_summary_model.dart';

class PaymentWalletCard extends StatelessWidget {
  final PaymentDashboardSummary? dashboardData;
  final bool hideAmounts;
  final VoidCallback onToggleVisibility;

  const PaymentWalletCard({
    super.key,
    required this.dashboardData,
    required this.hideAmounts,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.eLearningBtnColor1,
            Color(0xFF1D4ED8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.eLearningBtnColor1.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Expected Revenue',
                  style: AppTextStyles.normal500(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ),
              _VisibilityPill(
                hideAmounts: hideAmounts,
                onTap: onToggleVisibility,
              ),
            ],
          ),
          const SizedBox(height: 18),
          PaymentAmountText(
            value: dashboardData?.invoiced ?? 0,
            color: Colors.white,
            fontSize: 32,
            iconSize: 24,
            hideAmount: hideAmounts,
          ),
          const SizedBox(height: 12),
          Text(
            'Total invoices raised for the active term',
            style: AppTextStyles.normal400(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisibilityPill extends StatelessWidget {
  final bool hideAmounts;
  final VoidCallback onTap;

  const _VisibilityPill({
    required this.hideAmounts,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hideAmounts
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                size: 15,
                color: Colors.white,
              ),
              const SizedBox(width: 6),
              Text(
                hideAmounts ? 'Show' : 'Hide',
                style: AppTextStyles.normal600(
                  fontSize: 12,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
