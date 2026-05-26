import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';

class ReceiptSummaryCard extends StatelessWidget {
  static final NumberFormat _moneyFormat = NumberFormat('#,##0.00');

  final double totalAmount;
  final bool hideAmount;
  final VoidCallback onToggleAmount;

  const ReceiptSummaryCard({
    super.key,
    required this.totalAmount,
    required this.hideAmount,
    required this.onToggleAmount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Colors.white,
            Color(0xFFFFFBF8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDF5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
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
                  color: const Color(0xFFFFF4EF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF4B39D)),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Color(0xFFC2410C),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total received',
                      style: AppTextStyles.normal700(
                        fontSize: 15,
                        color: AppColors.backgroundDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Confirmed receipt payments',
                      style: AppTextStyles.normal400(
                        fontSize: 12,
                        color: AppColors.text10Light,
                      ),
                    ),
                  ],
                ),
              ),
              _VisibilityButton(
                hideAmount: hideAmount,
                onTap: onToggleAmount,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9FC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8EDF5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const NairaSvgIcon(
                        color: AppColors.backgroundDark,
                        width: 22,
                        height: 22,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        hideAmount ? '****' : _moneyFormat.format(totalAmount),
                        style: AppTextStyles.normal700(
                          fontSize: 30,
                          color: AppColors.backgroundDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 56,
                  height: 3,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC2410C),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'For the selected report period',
                  style: AppTextStyles.normal400(
                    fontSize: 12,
                    color: AppColors.text10Light,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VisibilityButton extends StatelessWidget {
  final bool hideAmount;
  final VoidCallback onTap;

  const _VisibilityButton({
    required this.hideAmount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: hideAmount ? 'Show amount' : 'Hide amount',
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: AppColors.backgroundDark,
        minimumSize: const Size(36, 36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE5EAF3)),
        ),
      ),
      icon: Icon(
        hideAmount ? Icons.visibility_off_rounded : Icons.visibility_rounded,
        size: 18,
      ),
    );
  }
}
