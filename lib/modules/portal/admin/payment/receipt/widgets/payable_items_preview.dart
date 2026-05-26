import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class PayableItemsPreview extends StatelessWidget {
  final List<PaymentInvoiceDetail> items;

  const PayableItemsPreview({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final visibleItems = items.take(3).toList();
    final hiddenCount = items.length - visibleItems.length;

    return Column(
      children: [
        ...visibleItems.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.feeName,
                    style: AppTextStyles.normal400(
                      fontSize: 12,
                      color: AppColors.backgroundDark,
                    ),
                  ),
                ),
                Text(
                  formatPaymentAmount(item.amount),
                  style: AppTextStyles.normal600(
                    fontSize: 12,
                    color: AppColors.backgroundDark,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hiddenCount > 0)
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '+$hiddenCount more items',
              style: AppTextStyles.normal500(
                fontSize: 12,
                color: AppColors.text10Light,
              ),
            ),
          ),
      ],
    );
  }
}
