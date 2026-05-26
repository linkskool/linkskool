import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';

class ExpenditureSummaryCard extends StatelessWidget {
  static final NumberFormat _moneyFormat = NumberFormat('#,##0.00');

  final double totalAmount;
  final bool hideAmount;
  final VoidCallback onToggleAmount;

  const ExpenditureSummaryCard({
    super.key,
    required this.totalAmount,
    required this.hideAmount,
    required this.onToggleAmount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDC2626), Color(0xFF991B1B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFDC2626).withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Spent',
                  style: AppTextStyles.normal500(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ),
              _VisibilityPill(
                hideAmount: hideAmount,
                onTap: onToggleAmount,
              ),
            ],
          ),
          const SizedBox(height: 18),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NairaSvgIcon(
                  color: Colors.white,
                  width: 24,
                  height: 24,
                ),
                const SizedBox(width: 4),
                Text(
                  hideAmount ? '****' : _moneyFormat.format(totalAmount),
                  style: AppTextStyles.normal700(
                    fontSize: 32,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Recorded expenses for the selected report period',
            style: AppTextStyles.normal400(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisibilityPill extends StatelessWidget {
  final bool hideAmount;
  final VoidCallback onTap;

  const _VisibilityPill({
    required this.hideAmount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                hideAmount
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                size: 15,
                color: Colors.white,
              ),
              const SizedBox(width: 6),
              Text(
                hideAmount ? 'Show' : 'Hide',
                style: AppTextStyles.normal600(
                  fontSize: 12,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
