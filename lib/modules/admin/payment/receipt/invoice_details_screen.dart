import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:linkschool/modules/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/paid_items_sheet.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/payment_amount_pill.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/partial_payment_notice.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/student_invoice_summary_card.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/custom_toaster.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/model/admin/payment_model.dart';
import 'package:linkschool/modules/providers/admin/payment/payment_provider.dart';
import 'package:linkschool/modules/services/admin/payment/payment_service.dart';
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
  final Map<String, bool> _selectedFees = {};
  bool _selectAll = false;

  final _provider = locator<AdminPaymentProvider>();
  PaymentService get _paymentService => locator<PaymentService>();

  @override
  void initState() {
    super.initState();
    _initializeSelections();
  }

  Set<String> get _paidFeeIds {
    return widget.invoice.itemsPaid.map((fee) => fee.feeId).toSet();
  }

  List<PaymentInvoiceDetail> get _payableFees {
    final paidFeeIds = _paidFeeIds;
    return widget.invoice.invoiceDetails
        .where((fee) => fee.amount > 0 && !paidFeeIds.contains(fee.feeId))
        .toList();
  }

  List<PaymentInvoiceDetail> get _selectedFeeItems {
    return _payableFees
        .where((fee) => _selectedFees[fee.feeId] == true)
        .toList();
  }

  double get _selectedTotal {
    return _selectedFeeItems.fold(0, (sum, fee) => sum + fee.amount);
  }

  void _initializeSelections() {
    for (final fee in _payableFees) {
      _selectedFees[fee.feeId] = true;
    }
    _selectAll = _payableFees.isNotEmpty;
  }

  void _toggleSelectAll(bool? value) {
    setState(() {
      _selectAll = value ?? false;
      for (final fee in _payableFees) {
        _selectedFees[fee.feeId] = _selectAll;
      }
    });
  }

  void _toggleFee(String feeId, bool? value) {
    setState(() {
      _selectedFees[feeId] = value ?? false;
      _selectAll =
          _payableFees.every((fee) => _selectedFees[fee.feeId] == true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final className =
        _provider.getClassName(widget.student.classId) ?? 'Unknown Class';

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
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  StudentInvoiceSummaryCard(
                    student: widget.student,
                    className: className,
                  ),
                  const SizedBox(height: 14),
                  _InvoiceSummaryCard(invoice: widget.invoice),
                  if (widget.invoice.hasPartialPayment) ...[
                    const SizedBox(height: 10),
                    PartialPaymentNotice(invoice: widget.invoice),
                  ],
                  if (widget.invoice.hasPaidItems) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: _showPaidItems,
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
                    ),
                  ],
                  const SizedBox(height: 18),
                  _buildSelectionHeader(),
                  const SizedBox(height: 10),
                  if (_payableFees.isEmpty)
                    const _EmptyPayableItems()
                  else
                    ..._payableFees.map(_buildFeeItem),
                  const SizedBox(height: 90),
                ],
              ),
            ),
            _PaymentActionBar(
              selectedTotal: _selectedTotal,
              onProceed: _selectedTotal == 0 ? null : _showPaymentBottomSheet,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionHeader() {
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
              value: _selectAll,
              onChanged: _payableFees.isEmpty ? null : _toggleSelectAll,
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

  Widget _buildFeeItem(PaymentInvoiceDetail fee) {
    final isSelected = _selectedFees[fee.feeId] ?? false;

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
          onTap: () => _toggleFee(fee.feeId, !isSelected),
          splashColor: const Color(0xFFE76F51).withValues(alpha: 0.10),
          highlightColor: const Color(0xFFE76F51).withValues(alpha: 0.04),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Checkbox(
                  value: isSelected,
                  onChanged: (value) => _toggleFee(fee.feeId, value),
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

  void _showPaidItems() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaidItemsSheet(items: widget.invoice.itemsPaid),
    );
  }

  void _showPaymentBottomSheet() {
    final selectedFees = _selectedFeeItems;

    if (selectedFees.isEmpty) {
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
        return _PaymentBottomSheet(
          student: widget.student,
          invoice: widget.invoice,
          fees: selectedFees,
          totalAmount: _selectedTotal,
          paymentService: _paymentService,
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

class _InvoiceSummaryCard extends StatelessWidget {
  final PaymentUnpaidInvoice invoice;

  const _InvoiceSummaryCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${invoice.termFeesText} • ${invoice.sessionText}',
            style: AppTextStyles.normal700(
              fontSize: 16,
              color: AppColors.backgroundDark,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PaymentAmountPill(
                  label: 'Invoiced',
                  value: formatPaymentAmount(invoice.amount),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PaymentAmountPill(
                  label: 'Paid',
                  value: formatPaymentAmount(invoice.amountPaid),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PaymentAmountPill(
            label: 'Balance due',
            value: formatPaymentAmount(invoice.amountDue),
          ),
        ],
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

class _PaymentActionBar extends StatelessWidget {
  final double selectedTotal;
  final VoidCallback? onProceed;

  const _PaymentActionBar({
    required this.selectedTotal,
    required this.onProceed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE5EAF3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Selected total',
                  style: AppTextStyles.normal600(
                    fontSize: 15,
                    color: AppColors.backgroundDark,
                  ),
                ),
                Text(
                  formatPaymentAmount(selectedTotal),
                  style: AppTextStyles.normal700(
                    fontSize: 20,
                    color: const Color(0xFFC2410C),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onProceed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE76F51),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Proceed to pay',
                  style: AppTextStyles.normal600(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentBottomSheet extends StatefulWidget {
  final PaymentUnpaidStudent student;
  final PaymentUnpaidInvoice invoice;
  final List<PaymentInvoiceDetail> fees;
  final double totalAmount;
  final PaymentService paymentService;
  final VoidCallback onPaymentSuccess;
  final Function(String) onPaymentError;

  const _PaymentBottomSheet({
    required this.student,
    required this.invoice,
    required this.fees,
    required this.totalAmount,
    required this.paymentService,
    required this.onPaymentSuccess,
    required this.onPaymentError,
  });

  @override
  State<_PaymentBottomSheet> createState() => _PaymentBottomSheetState();
}

class _PaymentBottomSheetState extends State<_PaymentBottomSheet> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  DateTime? _selectedDate;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.totalAmount.toStringAsFixed(2);
    _selectedDate = DateTime.now();
    _dateController.text =
        '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}';
    _referenceController.text = 'REF${DateTime.now().millisecondsSinceEpoch}';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked == null || picked == _selectedDate) return;

    setState(() {
      _selectedDate = picked;
      _dateController.text = '${picked.day}/${picked.month}/${picked.year}';
    });
  }

  Future<void> _processPayment() async {
    if (_referenceController.text.isEmpty) {
      widget.onPaymentError('Please enter a payment reference');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final success = await widget.paymentService.makePayment(
        invoiceId: widget.invoice.id.toString(),
        reference: _referenceController.text,
        studentId: widget.student.studentId,
        regNo: widget.student.regNo,
        name: widget.student.name,
        fees: widget.fees,
        amount: widget.totalAmount,
        classId: widget.student.classId,
        levelId: widget.student.levelId,
        year: widget.invoice.year,
        term: widget.invoice.term,
      );

      if (success) {
        widget.onPaymentSuccess();
      } else {
        widget.onPaymentError('Payment processing failed. Please try again.');
      }
    } catch (e) {
      widget.onPaymentError('An error occurred: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Payment details',
                style: AppTextStyles.normal700(
                  fontSize: 20,
                  color: AppColors.backgroundDark,
                ),
              ),
              IconButton(
                icon:
                    SvgPicture.asset('assets/icons/profile/cancel_receipt.svg'),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInputField('Student name', widget.student.name, enabled: false),
          const SizedBox(height: 16),
          _buildInputField(
            'Amount',
            formatPaymentAmount(widget.totalAmount),
            controller: _amountController,
          ),
          const SizedBox(height: 16),
          _buildInputField(
            'Reference',
            'Enter payment reference',
            controller: _referenceController,
          ),
          const SizedBox(height: 16),
          _buildDateInputField(context, 'Payment Date'),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : _processPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE76F51),
                foregroundColor: Colors.white,
                elevation: 0,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isProcessing
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      'Process payment',
                      style: AppTextStyles.normal600(fontSize: 16),
                    ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildInputField(
    String label,
    String hint, {
    bool enabled = true,
    TextEditingController? controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.normal500(
            fontSize: 15,
            color: AppColors.backgroundDark,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          enabled: enabled,
          controller: enabled ? controller : TextEditingController(text: hint),
          decoration: InputDecoration(
            hintText: enabled ? hint : null,
            filled: true,
            fillColor: const Color(0xFFF7F9FC),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE5EAF3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE5EAF3)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateInputField(BuildContext context, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.normal500(
            fontSize: 15,
            color: AppColors.backgroundDark,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: const Color(0xFFF7F9FC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE5EAF3)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _selectDate(context),
            splashColor: const Color(0xFFE76F51).withValues(alpha: 0.10),
            highlightColor: const Color(0xFFE76F51).withValues(alpha: 0.04),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_dateController.text),
                  SvgPicture.asset('assets/icons/profile/calendar_icon.svg'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
