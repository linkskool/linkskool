import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/invoice_details_screen.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/outstanding_invoice_card.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/paid_items_sheet.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/student_invoice_summary_card.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';
import 'package:linkschool/modules/portal/providers/admin/payment/payment_provider.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

class StudentOutstandingInvoicesScreen extends StatelessWidget {
  final PaymentUnpaidStudent student;

  const StudentOutstandingInvoicesScreen({
    super.key,
    required this.student,
  });

  @override
  Widget build(BuildContext context) {
    final provider = locator<AdminPaymentProvider>();
    final className = provider.getClassName(student.classId) ?? 'Unknown Class';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F9FC),
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.backgroundDark,
          ),
        ),
        title: Text(
          'Outstanding invoices',
          style: AppTextStyles.normal700(
            fontSize: 22,
            color: AppColors.backgroundDark,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            StudentInvoiceSummaryCard(
              student: student,
              className: className,
            ),
            const SizedBox(height: 16),
            Text(
              'Select invoice to pay',
              style: AppTextStyles.normal700(
                fontSize: 16,
                color: AppColors.backgroundDark,
              ),
            ),
            const SizedBox(height: 10),
            ...student.invoices.map(
              (invoice) => OutstandingInvoiceCard(
                invoice: invoice,
                onPay: () => _openPaymentDetail(context, invoice),
                onViewPaidItems: invoice.hasPaidItems
                    ? () => _showPaidItems(context, invoice)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openPaymentDetail(
    BuildContext context,
    PaymentUnpaidInvoice invoice,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InvoiceDetailsScreen(
          student: student,
          invoice: invoice,
        ),
      ),
    );
  }

  void _showPaidItems(BuildContext context, PaymentUnpaidInvoice invoice) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaidItemsSheet(items: invoice.itemsPaid),
    );
  }
}
