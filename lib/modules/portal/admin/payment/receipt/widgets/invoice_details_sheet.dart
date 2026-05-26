import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/controllers/invoice_details_controller.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class InvoiceDetailsSheet extends StatefulWidget {
  final InvoiceDetailsController controller;
  final VoidCallback onPaymentSuccess;
  final ValueChanged<String> onPaymentError;

  const InvoiceDetailsSheet({
    super.key,
    required this.controller,
    required this.onPaymentSuccess,
    required this.onPaymentError,
  });

  @override
  State<InvoiceDetailsSheet> createState() => _InvoiceDetailsSheetState();
}

class _InvoiceDetailsSheetState extends State<InvoiceDetailsSheet> {
  final TextEditingController _referenceController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _dateController.text = _formatDate(_selectedDate!);
    _referenceController.text = widget.controller.generatePaymentReference();
  }

  @override
  void dispose() {
    _referenceController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        var tempDate = _selectedDate ?? DateTime.now();

        return SafeArea(
          top: false,
          child: SizedBox(
            height: 320,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Payment date',
                        style: AppTextStyles.normal700(
                          fontSize: 18,
                          color: AppColors.backgroundDark,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, tempDate),
                        child: Text(
                          'Done',
                          style: AppTextStyles.normal700(
                            fontSize: 15,
                            color: const Color(0xFFE76F51),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    dateOrder: DatePickerDateOrder.dmy,
                    initialDateTime: tempDate,
                    minimumDate: DateTime(2000),
                    maximumDate: DateTime.now().add(
                      const Duration(days: 365 * 5),
                    ),
                    onDateTimeChanged: (date) => tempDate = date,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked == null || picked == _selectedDate) return;

    setState(() {
      _selectedDate = picked;
      _dateController.text = _formatDate(picked);
    });
  }

  Future<void> _processPayment() async {
    final result = await widget.controller.processPayment(
      reference: _referenceController.text,
    );

    if (!mounted) return;

    if (result.isSuccess) {
      widget.onPaymentSuccess();
      return;
    }

    widget.onPaymentError(result.errorMessage ?? 'Payment failed');
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 10,
          ),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD6DDE8),
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Invoice details',
                      style: AppTextStyles.normal700(
                        fontSize: 20,
                        color: AppColors.backgroundDark,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFF7F9FC),
                        foregroundColor: AppColors.backgroundDark,
                        minimumSize: const Size(36, 36),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: const BorderSide(color: Color(0xFFE5EAF3)),
                        ),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _PaymentAmountSummary(
                  amount: formatPaymentAmount(widget.controller.selectedTotal),
                ),
                const SizedBox(height: 20),
                _PaymentInputField(
                  label: 'Reference',
                  value: 'Enter payment reference',
                  controller: _referenceController,
                ),
                const SizedBox(height: 16),
                _PaymentDateField(
                  label: 'Payment Date',
                  value: _dateController.text,
                  onTap: () => _selectDate(context),
                ),
                if (widget.controller.isProcessingPayment) ...[
                  const SizedBox(height: 20),
                  const _PaymentProgressIndicator(),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: widget.controller.isProcessingPayment
                        ? null
                        : _processPayment,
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
                      widget.controller.isProcessingPayment
                          ? 'Processing payment'
                          : 'Process payment',
                      style: AppTextStyles.normal600(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PaymentInputField extends StatelessWidget {
  final String label;
  final String value;
  final TextEditingController? controller;

  const _PaymentInputField({
    required this.label,
    required this.value,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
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
          controller: controller,
          decoration: InputDecoration(
            hintText: value,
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
}

class _PaymentProgressIndicator extends StatelessWidget {
  const _PaymentProgressIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Submitting payment...',
            style: AppTextStyles.normal600(
              fontSize: 13,
              color: AppColors.backgroundDark,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: const LinearProgressIndicator(
              minHeight: 4,
              backgroundColor: Color(0xFFE5EAF3),
              color: Color(0xFFE76F51),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentAmountSummary extends StatelessWidget {
  final String amount;

  const _PaymentAmountSummary({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFFE5EAF3).withValues(alpha: 0.85),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Amount to pay',
            style: AppTextStyles.normal600(
              fontSize: 13,
              color: AppColors.text10Light,
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                amount,
                style: AppTextStyles.normal700(
                  fontSize: 28,
                  color: AppColors.backgroundDark,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _PaymentDateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _PaymentDateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
            onTap: onTap,
            splashColor: const Color(0xFFE76F51).withValues(alpha: 0.10),
            highlightColor: const Color(0xFFE76F51).withValues(alpha: 0.04),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(value),
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 18,
                    color: AppColors.backgroundDark,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
