import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/partial_payment_notice.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/payable_items_preview.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/payment_amount_pill.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class OutstandingInvoiceCard extends StatelessWidget {
  final PaymentUnpaidInvoice invoice;
  final VoidCallback onPay;
  final VoidCallback? onViewPaidItems;

  const OutstandingInvoiceCard({
    super.key,
    required this.invoice,
    required this.onPay,
    required this.onViewPaidItems,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: invoice.hasPartialPayment
              ? const Color(0xFFF4B39D)
              : const Color(0xFFE5EAF3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFE76F51).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  color: Color(0xFFE76F51),
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${invoice.termFeesText} • ${invoice.sessionText}',
                      style: AppTextStyles.normal700(
                        fontSize: 15,
                        color: AppColors.backgroundDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${invoice.invoiceDetails.length} payable items',
                      style: AppTextStyles.normal400(
                        fontSize: 12,
                        color: AppColors.text10Light,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatPaymentAmount(invoice.amountDue),
                    style: AppTextStyles.normal700(
                      fontSize: 15,
                      color: const Color(0xFFC2410C),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Due',
                    style: AppTextStyles.normal400(
                      fontSize: 11,
                      color: AppColors.text10Light,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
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
          if (invoice.hasPartialPayment) ...[
            const SizedBox(height: 10),
            PartialPaymentNotice(invoice: invoice),
          ],
          if (invoice.invoiceDetails.isNotEmpty) ...[
            const SizedBox(height: 12),
            PayableItemsPreview(items: invoice.invoiceDetails),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              if (onViewPaidItems != null) ...[
                Expanded(
                  child: OutlinedButton(
                    onPressed: onViewPaidItems,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFC2410C),
                      side: const BorderSide(color: Color(0xFFF4B39D)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('View paid items'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ElevatedButton(
                  onPressed: onPay,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE76F51),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Pay balance'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
