import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class PaymentActionBar extends StatelessWidget {
  final double selectedTotal;
  final VoidCallback? onProceed;

  const PaymentActionBar({
    super.key,
    required this.selectedTotal,
    required this.onProceed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5EAF3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Selected total',
                  style: AppTextStyles.normal600(
                    fontSize: 15,
                    color: AppColors.backgroundDark,
                  ),
                ),
                Text(
                  formatPaymentAmount(selectedTotal),
                  style: AppTextStyles.normal700(
                    fontSize: 20,
                    color: const Color(0xFFC2410C),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onProceed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE76F51),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Proceed to pay',
                  style: AppTextStyles.normal600(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
