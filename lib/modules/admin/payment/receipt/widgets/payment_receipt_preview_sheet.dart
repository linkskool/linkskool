import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';
import 'package:linkschool/modules/model/admin/payment_model.dart';

class PaymentReceiptPreviewSheet extends StatelessWidget {
  final PaymentPaidInvoice invoice;
  final String levelName;
  final String className;

  const PaymentReceiptPreviewSheet({
    super.key,
    required this.invoice,
    required this.levelName,
    required this.className,
  });

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.5,
      expand: false,
      builder: (_, controller) {
        return SingleChildScrollView(
          controller: controller,
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                const SizedBox(height: 24),
                invoice.status == 1
                    ? SvgPicture.asset(
                        'assets/icons/profile/success_receipt_icon.svg',
                        width: 80,
                        height: 80,
                      )
                    : SvgPicture.asset(
                        'assets/icons/profile/failed_receipt_icon.svg',
                        width: 80,
                        height: 80,
                      ),
                const SizedBox(height: 16),
                Text(
                  invoice.termText,
                  style: AppTextStyles.normal600(
                    fontSize: 20,
                    color: const Color.fromRGBO(47, 85, 221, 1),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const NairaSvgIcon(color: AppColors.paymentTxtColor2),
                    const SizedBox(width: 4),
                    Text(
                      invoice.amount.toStringAsFixed(2),
                      style: AppTextStyles.normal700(
                        fontSize: 24,
                        color: AppColors.paymentTxtColor2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      _ReceiptRow(label: 'Date', value: invoice.date),
                      _ReceiptRow(label: 'Name', value: invoice.name),
                      _ReceiptRow(label: 'Level', value: levelName),
                      _ReceiptRow(label: 'Class', value: className),
                      _ReceiptRow(
                        label: 'Registration Number',
                        value: invoice.regNo,
                      ),
                      _ReceiptRow(label: 'Session', value: invoice.sessionText),
                      _ReceiptRow(label: 'Term', value: invoice.termFeesText),
                      _ReceiptRow(
                        label: 'Reference Number',
                        value: invoice.reference,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromRGBO(47, 85, 221, 1),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Close',
                      style: AppTextStyles.normal500(
                        fontSize: 18,
                        color: AppColors.backgroundLight,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReceiptRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.normal500(
              fontSize: 14,
              color: Colors.grey[600]!,
            ),
          ),
          Text(
            value,
            style: AppTextStyles.normal600(
              fontSize: 14,
              color: AppColors.backgroundDark,
            ),
          ),
        ],
      ),
    );
  }
}
