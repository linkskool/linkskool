import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/controllers/invoice_details_controller.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/invoice_payable_items_section.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/invoice_summary_card.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/paid_items_sheet.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/payment_action_bar.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/invoice_details_sheet.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/partial_payment_notice.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/student_invoice_summary_card.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/custom_toaster.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';
import 'package:linkschool/modules/portal/providers/admin/payment/payment_provider.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

class InvoiceDetailsScreen extends StatefulWidget {
  final PaymentUnpaidStudent student;
  final PaymentUnpaidInvoice invoice;

  const InvoiceDetailsScreen({
    super.key,
    required this.student,
    required this.invoice,
  });

  @override
  State<InvoiceDetailsScreen> createState() => _InvoiceDetailsScreenState();
}

class _InvoiceDetailsScreenState extends State<InvoiceDetailsScreen> {
  late final InvoiceDetailsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = InvoiceDetailsController(
      provider: locator<AdminPaymentProvider>(),
      student: widget.student,
      invoice: widget.invoice,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          'Invoice details',
          style: AppTextStyles.normal700(
            fontSize: 22,
            color: AppColors.backgroundDark,
          ),
        ),
      ),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      StudentInvoiceSummaryCard(
                        student: widget.student,
                        className: _controller.className,
                      ),
                      const SizedBox(height: 14),
                      InvoiceSummaryCard(invoice: widget.invoice),
                      if (widget.invoice.hasPartialPayment) ...[
                        const SizedBox(height: 10),
                        PartialPaymentNotice(invoice: widget.invoice),
                      ],
                      if (widget.invoice.hasPaidItems) ...[
                        const SizedBox(height: 10),
                        _PaidItemsButton(onPressed: _showPaidItems),
                      ],
                      const SizedBox(height: 18),
                      InvoicePayableItemsSection(controller: _controller),
                      const SizedBox(height: 90),
                    ],
                  ),
                ),
                PaymentActionBar(
                  selectedTotal: _controller.selectedTotal,
                  onProceed: _controller.selectedTotal == 0
                      ? null
                      : _showPaymentBottomSheet,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showPaidItems() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaidItemsSheet(items: widget.invoice.itemsPaid),
    );
  }

  void _showPaymentBottomSheet() {
    if (_controller.selectedFeeItems.isEmpty) {
      CustomToaster.toastError(
        context,
        'No Fees Selected',
        'Please select at least one fee to proceed with payment',
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return InvoiceDetailsSheet(
          controller: _controller,
          onPaymentSuccess: () {
            Navigator.pop(context);
            Navigator.pop(context);
            CustomToaster.toastSuccess(
              context,
              'Payment Successful',
              'Payment has been processed successfully',
            );
          },
          onPaymentError: (error) {
            Navigator.pop(context);
            CustomToaster.toastError(context, 'Payment Failed', error);
          },
        );
      },
    );
  }
}

class _PaidItemsButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _PaidItemsButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.history_rounded, size: 18),
        label: const Text('View previous paid items'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFC2410C),
          side: const BorderSide(color: Color(0xFFF4B39D)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
