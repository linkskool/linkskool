import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/payment_amount_pill.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class InvoiceSummaryCard extends StatelessWidget {
  final PaymentUnpaidInvoice invoice;

  const InvoiceSummaryCard({
    super.key,
    required this.invoice,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${invoice.termFeesText} • ${invoice.sessionText}',
            style: AppTextStyles.normal700(
              fontSize: 16,
              color: AppColors.backgroundDark,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PaymentAmountPill(
                  label: 'Invoiced',
                  value: formatPaymentAmount(invoice.amount),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PaymentAmountPill(
                  label: 'Paid',
                  value: formatPaymentAmount(invoice.amountPaid),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PaymentAmountPill(
            label: 'Balance due',
            value: formatPaymentAmount(invoice.amountDue),
          ),
        ],
      ),
    );
  }
}
