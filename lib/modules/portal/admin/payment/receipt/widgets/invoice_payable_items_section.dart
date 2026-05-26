import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/controllers/invoice_details_controller.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class InvoicePayableItemsSection extends StatelessWidget {
  final InvoiceDetailsController controller;

  const InvoicePayableItemsSection({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final payableFees = controller.payableFees;

    return Column(
      children: [
        _SelectionHeader(controller: controller),
        const SizedBox(height: 10),
        if (payableFees.isEmpty)
          const _EmptyPayableItems()
        else
          ...payableFees.map(
            (fee) => _PayableInvoiceItemTile(
              fee: fee,
              isSelected: controller.isFeeSelected(fee),
              onChanged: (value) => controller.toggleFee(fee.feeId, value),
            ),
          ),
      ],
    );
  }
}

class _SelectionHeader extends StatelessWidget {
  final InvoiceDetailsController controller;

  const _SelectionHeader({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Select items to pay',
          style: AppTextStyles.normal700(
            fontSize: 16,
            color: AppColors.backgroundDark,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: controller.selectAll,
              onChanged: controller.payableFees.isEmpty
                  ? null
                  : controller.toggleSelectAll,
              activeColor: const Color(0xFFE76F51),
            ),
            Text(
              'All',
              style: AppTextStyles.normal500(
                fontSize: 13,
                color: AppColors.backgroundDark,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PayableInvoiceItemTile extends StatelessWidget {
  final PaymentInvoiceDetail fee;
  final bool isSelected;
  final ValueChanged<bool?> onChanged;

  const _PayableInvoiceItemTile({
    required this.fee,
    required this.isSelected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE5EAF3)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(!isSelected),
          splashColor: const Color(0xFFE76F51).withValues(alpha: 0.10),
          highlightColor: const Color(0xFFE76F51).withValues(alpha: 0.04),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Checkbox(
                  value: isSelected,
                  onChanged: onChanged,
                  activeColor: const Color(0xFFE76F51),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fee.feeName,
                    style: AppTextStyles.normal600(
                      fontSize: 14,
                      color: AppColors.backgroundDark,
                    ),
                  ),
                ),
                Text(
                  formatPaymentAmount(fee.amount),
                  style: AppTextStyles.normal700(
                    fontSize: 14,
                    color: AppColors.backgroundDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyPayableItems extends StatelessWidget {
  const _EmptyPayableItems();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Text(
        'No unpaid items available for this invoice.',
        style: AppTextStyles.normal500(
          fontSize: 14,
          color: AppColors.text10Light,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
