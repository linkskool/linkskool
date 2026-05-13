import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:linkschool/modules/admin/payment/receipt/controllers/invoice_details_controller.dart';
import 'package:linkschool/modules/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';

class PaymentDetailsSheet extends StatefulWidget {
  final InvoiceDetailsController controller;
  final VoidCallback onPaymentSuccess;
  final ValueChanged<String> onPaymentError;

  const PaymentDetailsSheet({
    super.key,
    required this.controller,
    required this.onPaymentSuccess,
    required this.onPaymentError,
  });

  @override
  State<PaymentDetailsSheet> createState() => _PaymentDetailsSheetState();
}

class _PaymentDetailsSheetState extends State<PaymentDetailsSheet> {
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
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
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
                    icon: SvgPicture.asset(
                      'assets/icons/profile/cancel_receipt.svg',
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _PaymentInputField(
                label: 'Student name',
                value: widget.controller.student.name,
                enabled: false,
              ),
              const SizedBox(height: 16),
              _PaymentInputField(
                label: 'Amount',
                value: formatPaymentAmount(widget.controller.selectedTotal),
                enabled: false,
              ),
              const SizedBox(height: 16),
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
                  child: widget.controller.isProcessingPayment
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
      },
    );
  }
}

class _PaymentInputField extends StatelessWidget {
  final String label;
  final String value;
  final bool enabled;
  final TextEditingController? controller;

  const _PaymentInputField({
    required this.label,
    required this.value,
    this.enabled = true,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return _ReadOnlyPaymentValue(
        label: label,
        value: value,
      );
    }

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

class _ReadOnlyPaymentValue extends StatelessWidget {
  final String label;
  final String value;

  const _ReadOnlyPaymentValue({
    required this.label,
    required this.value,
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
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F9FC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5EAF3)),
          ),
          child: Text(
            value,
            style: AppTextStyles.normal400(
              fontSize: 14,
              color: AppColors.backgroundDark,
            ),
          ),
        ),
      ],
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
