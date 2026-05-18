import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:url_launcher/url_launcher.dart';

import 'course_payment_availability.dart';

class CoursePaymentDialog extends StatelessWidget {
  static final Uri _whatsappHelpUri = Uri.parse('https://wa.me/2349047697293');

  final int amount;
  final VoidCallback onPaymentSuccess;
  final Future<bool> Function(String reference, int amountPaid)
      onPaymentCompleted;

  const CoursePaymentDialog({
    super.key,
    required this.amount,
    required this.onPaymentSuccess,
    required this.onPaymentCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.lock_clock_rounded,
                size: 42,
                color: AppColors.eLearningBtnColor1,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              CoursePaymentAvailability.unavailableTitle,
              style: AppTextStyles.normal700(
                fontSize: 20,
                color: AppColors.text4Light,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              CoursePaymentAvailability.unavailableMessage,
              style: AppTextStyles.normal400(
                fontSize: 14,
                color: AppColors.text7Light,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.eLearningBtnColor1,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text('OK'),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => launchUrl(
                _whatsappHelpUri,
                mode: LaunchMode.externalApplication,
              ),
              child: Text(
                'Need help? Chat with us on WhatsApp',
                style: AppTextStyles.normal600(
                  fontSize: 13,
                  color: AppColors.eLearningBtnColor1,
                ).copyWith(decoration: TextDecoration.underline),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
