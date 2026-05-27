import 'package:flutter/material.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class PaidInvoiceClassSheet extends StatelessWidget {
  final String levelName;
  final List<PaymentClass> classes;
  final ValueChanged<PaymentClass> onSelected;

  const PaidInvoiceClassSheet({
    super.key,
    required this.levelName,
    required this.classes,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9E1EE),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Change class',
              style: AppTextStyles.normal700(
                fontSize: 20,
                color: AppColors.backgroundDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              levelName,
              style: AppTextStyles.normal400(
                fontSize: 13,
                color: AppColors.text10Light,
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: classes.isEmpty
                  ? Center(
                      child: Text(
                        'No classes available',
                        style: AppTextStyles.normal500(
                          fontSize: 14,
                          color: AppColors.text10Light,
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: classes.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final classModel = classes[index];
                        return InkWell(
                          onTap: () => onSelected(classModel),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F9FC),
                              borderRadius: BorderRadius.circular(14),
                              border:
                                  Border.all(color: const Color(0xFFE5EAF3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.class_outlined,
                                  color: AppColors.eLearningBtnColor1,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    classModel.className,
                                    style: AppTextStyles.normal600(
                                      fontSize: 15,
                                      color: AppColors.backgroundDark,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.text10Light,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
