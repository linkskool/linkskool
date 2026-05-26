import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class PartialPaymentNotice extends StatelessWidget {
  final PaymentUnpaidInvoice invoice;

  const PartialPaymentNotice({
    super.key,
    required this.invoice,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4ED),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: Color(0xFFC2410C),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Partial payment made. Balance is ${formatPaymentAmount(invoice.amountDue)}.',
              style: AppTextStyles.normal500(
                fontSize: 12,
                color: const Color(0xFFC2410C),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
