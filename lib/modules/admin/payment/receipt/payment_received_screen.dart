import 'package:flutter/material.dart';
import 'package:linkschool/modules/admin/payment/receipt/controllers/payment_received_controller.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/paid_invoice_class_sheet.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/payment_receipt_preview_sheet.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/payment_received_header.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/payment_received_invoice_tile.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/payment_received_search_field.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/model/admin/payment_model.dart';
import 'package:linkschool/modules/providers/admin/payment/payment_provider.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

class PaymentReceivedScreen extends StatefulWidget {
  final int levelId;
  final int classId;
  final String levelName;
  final String className;

  const PaymentReceivedScreen({
    super.key,
    required this.levelId,
    required this.classId,
    required this.levelName,
    required this.className,
  });

  @override
  State<PaymentReceivedScreen> createState() => _PaymentReceivedScreenState();
}

class _PaymentReceivedScreenState extends State<PaymentReceivedScreen> {
  late final PaymentReceivedController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PaymentReceivedController(
      provider: locator<AdminPaymentProvider>(),
      levelId: widget.levelId,
      classId: widget.classId,
      levelName: widget.levelName,
      initialClassName: widget.className,
    )..addListener(_onControllerChanged);
    _controller.loadPaidInvoices();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onControllerChanged)
      ..dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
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
          'Received payments',
          style: AppTextStyles.normal700(
            fontSize: 22,
            color: AppColors.backgroundDark,
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.eLearningBtnColor1,
          onRefresh: _controller.loadPaidInvoices,
          child: _controller.isLoading
              ? const Center(child: CircularProgressIndicator())
              : _PaymentReceivedContent(
                  controller: _controller,
                  onChangeClass: _showClassSelectionOverlay,
                  onReceiptTap: _openReceipt,
                ),
        ),
      ),
    );
  }

  void _showClassSelectionOverlay() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return PaidInvoiceClassSheet(
          levelName: _controller.levelName,
          classes: _controller.availableClasses,
          onSelected: (classModel) {
            Navigator.pop(context);
            _controller.selectClass(classModel);
          },
        );
      },
    );
  }

  Future<void> _openReceipt(PaymentPaidInvoice invoice) async {
    try {
      await _controller.fetchReceipt(invoice);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load receipt: $e')),
      );
      return;
    }

    if (!mounted) return;
    _showReceiptOverlay(invoice);
  }

  void _showReceiptOverlay(PaymentPaidInvoice invoice) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return PaymentReceiptPreviewSheet(
          invoice: invoice,
          levelName: _controller.levelNameFor(invoice),
          className: _controller.classNameFor(invoice),
        );
      },
    );
  }
}

class _PaymentReceivedContent extends StatelessWidget {
  final PaymentReceivedController controller;
  final VoidCallback onChangeClass;
  final ValueChanged<PaymentPaidInvoice> onReceiptTap;

  const _PaymentReceivedContent({
    required this.controller,
    required this.onChangeClass,
    required this.onReceiptTap,
  });

  @override
  Widget build(BuildContext context) {
    final groupedInvoices = controller.groupedInvoices;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        PaymentReceivedHeader(
          levelName: controller.levelName,
          className: controller.selectedClass,
          stats: controller.stats,
          onChangeClass: onChangeClass,
        ),
        const SizedBox(height: 14),
        PaymentReceivedSearchField(
          onChanged: controller.updateSearchQuery,
        ),
        const SizedBox(height: 14),
        if (groupedInvoices.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 80),
            child: Center(child: Text('No payments found')),
          )
        else
          ...groupedInvoices.entries.map((entry) {
            final studentInvoices = entry.value;
            final firstInvoice = studentInvoices.first;
            final totalAmount = studentInvoices.fold(
              0.0,
              (sum, invoice) => sum + invoice.amount,
            );

            return PaymentReceivedInvoiceTile(
              invoice: firstInvoice,
              className: controller.classNameFor(firstInvoice),
              totalAmount: totalAmount,
              onTap: () => onReceiptTap(firstInvoice),
            );
          }),
      ],
    );
  }
}
