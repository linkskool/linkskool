import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';

class PaymentAmountText extends StatelessWidget {
  static final NumberFormat _moneyFormat = NumberFormat('#,##0.00');

  final double value;
  final Color color;
  final double fontSize;
  final double iconSize;
  final bool hideAmount;

  const PaymentAmountText({
    super.key,
    required this.value,
    required this.color,
    required this.fontSize,
    required this.iconSize,
    required this.hideAmount,
  });

  @override
  Widget build(BuildContext context) {
    if (hideAmount) {
      return Text(
        '****',
        style: AppTextStyles.normal700(
          fontSize: fontSize,
          color: color,
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NairaSvgIcon(color: color, width: iconSize, height: iconSize),
          const SizedBox(width: 4),
          Text(
            _moneyFormat.format(value),
            style: AppTextStyles.normal700(
              fontSize: fontSize,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
