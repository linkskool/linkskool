import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:linkschool/modules/providers/admin/payment/payment_provider.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

import '../../../common/app_colors.dart';
import '../../../common/constants.dart';
import '../../../common/text_styles.dart';
import '../../../common/widgets/portal/profile/naira_icon.dart';
import '../../../model/admin/payment_model.dart';
import 'student_payment_detail_screen.dart';

class StudentInvoiceSelectionScreen extends StatelessWidget {
  final PaymentUnpaidStudent student;

  const StudentInvoiceSelectionScreen({
    super.key,
    required this.student,
  });

  @override
  Widget build(BuildContext context) {
    final provider = locator<AdminPaymentProvider>();
    final brightness = Theme.of(context).brightness;
    final opacity = brightness == Brightness.light ? 0.1 : 0.15;
    final className = provider.getClassName(student.classId) ?? 'Unknown Class';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Image.asset('assets/icons/arrow_back.png',
              color: AppColors.paymentTxtColor1, width: 34.0, height: 34.0),
        ),
        centerTitle: true,
        title: Text('Select Invoice',
            style: AppTextStyles.normal600(
                fontSize: 24.0, color: AppColors.paymentTxtColor1)),
        backgroundColor: AppColors.backgroundLight,
        flexibleSpace: FlexibleSpaceBar(
          background: Stack(children: [
            Positioned.fill(
              child: Opacity(
                opacity: opacity,
                child: Image.asset('assets/images/background.png',
                    fit: BoxFit.cover),
              ),
            )
          ]),
        ),
      ),
      body: Container(
        decoration: Constants.customBoxDecoration(context),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    SvgPicture.asset('assets/icons/profile/payment_icon.svg',
                        width: 40, height: 40),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(student.name,
                              style: AppTextStyles.normal600(
                                  fontSize: 18,
                                  color: AppColors.backgroundDark)),
                          Text('Reg No: ${student.regNo}',
                              style: AppTextStyles.normal400(
                                  fontSize: 14, color: Colors.grey[600]!)),
                          Text(className,
                              style: AppTextStyles.normal400(
                                  fontSize: 14, color: Colors.grey[600]!)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Outstanding Invoices',
                  style: AppTextStyles.normal600(
                      fontSize: 18, color: AppColors.backgroundDark)),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: student.invoices.length,
                  itemBuilder: (context, index) =>
                      _buildInvoiceItem(context, student.invoices[index]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInvoiceItem(BuildContext context, PaymentUnpaidInvoice invoice) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: const Color.fromRGBO(47, 85, 221, 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: SvgPicture.asset(
              'assets/icons/e_learning/receipt_icon.svg',
              width: 24,
              height: 24,
              color: const Color.fromRGBO(47, 85, 221, 1),
            ),
          ),
        ),
        title: Text('${invoice.year} - Term ${invoice.term}',
            style: AppTextStyles.normal600(
                fontSize: 16, color: AppColors.backgroundDark)),
        subtitle: Text(invoice.sessionText,
            style: AppTextStyles.normal400(
                fontSize: 14, color: Colors.grey[600]!)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NairaSvgIcon(color: AppColors.paymentTxtColor3),
                const SizedBox(width: 4),
                Text(invoice.totalAmount.toStringAsFixed(2),
                    style: AppTextStyles.normal700(
                        fontSize: 16, color: AppColors.paymentTxtColor3)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
                '${invoice.invoiceDetails.where((d) => d.amount > 0).length} fees',
                style: AppTextStyles.normal400(
                    fontSize: 12, color: Colors.grey[600]!)),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StudentPaymentDetailScreen(
              student: student,
              invoice: invoice,
            ),
          ),
        ),
      ),
    );
  }
}
