import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:linkschool/modules/auth/provider/auth_provider.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/portal/model/student/payment_model.dart';
import 'package:linkschool/modules/portal/providers/student/payment_submission_provider.dart';
import 'package:linkschool/modules/portal/student/payment/paystack_webview.dart';
import 'package:linkschool/modules/portal/student/payment/student_payment_home_screen.dart';
import 'package:provider/provider.dart';

class StudentViewDetailPaymentDialog extends StatefulWidget {
  final StudentInvoice invoice;

  const StudentViewDetailPaymentDialog({super.key, required this.invoice});

  @override
  State<StudentViewDetailPaymentDialog> createState() =>
      _StudentViewDetailPaymentDialogState();
}

class _StudentViewDetailPaymentDialogState
    extends State<StudentViewDetailPaymentDialog> {
  late Set<int> _selectedFeeIds;

  @override
  void initState() {
    super.initState();
    // Pre-select all outstanding items
    _selectedFeeIds =
        widget.invoice.outstandingItems.map((i) => i.feeId).toSet();
  }

  double get _selectedTotal => widget.invoice.outstandingItems
      .where((i) => _selectedFeeIds.contains(i.feeId))
      .fold(0, (sum, i) => sum + i.amount);

  bool get _selectAll =>
      _selectedFeeIds.length == widget.invoice.outstandingItems.length;

  void _toggleSelectAll(bool? value) {
    setState(() {
      if (value == true) {
        _selectedFeeIds =
            widget.invoice.outstandingItems.map((i) => i.feeId).toSet();
      } else {
        _selectedFeeIds = {};
      }
    });
  }

  void _toggleFee(int feeId, bool? value) {
    setState(() {
      if (value == true) {
        _selectedFeeIds.add(feeId);
      } else {
        _selectedFeeIds.remove(feeId);
      }
    });
  }

  void _onProceed() {
    if (_selectedFeeIds.isEmpty) return;
    _showEmailSheet();
  }

  void _showPaidItems() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PaidItemsSheet(items: widget.invoice.itemsPaid),
    );
  }

  void _showEmailSheet() {
    final userBox = Hive.box('userData');
    final cachedEmail = userBox.get('payment_email') as String?;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _EmailConfirmSheet(
        selectedTotal: _selectedTotal,
        cachedEmail: cachedEmail,
        onConfirm: (email) => _startPayment(email),
      ),
    );
  }

  Future<void> _startPayment(String email) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final provider = Provider.of<PaymentProvider>(context, listen: false);
    final userBox = Hive.box('userData');

    final classId = int.parse(userBox.get('class_id') as String);
    final levelId = int.parse(userBox.get('level_id') as String);
    final regNo = userBox.get('registration_no') as String? ?? '';
    final year = int.parse(auth.user!.settings.year);
    final term = auth.user!.settings.term;

    final selectedItems = widget.invoice.outstandingItems
        .where((i) => _selectedFeeIds.contains(i.feeId))
        .map((i) => i.toRequestMap())
        .toList();

    try {
      final result = await provider.initializeCheckout(
        studentId: auth.user!.id,
        invoiceId: widget.invoice.id.toString(),
        amount: _selectedTotal.toInt(),
        email: email,
        invoiceDetails: selectedItems,
        classId: classId,
        levelId: levelId,
        year: year,
        term: term,
        regNo: regNo,
        name: auth.user!.name,
      );

      // Cache the email for future payments
      userBox.put('payment_email', email);

      if (!mounted) return;
      Navigator.pop(context); // close email sheet

      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaystackWebView(
            checkoutUrl: result.checkoutUrl,
            amount: _selectedTotal,
            reference: result.reference,
            onComplete: () => provider.checkPaymentStatus(result.reference),
            onDone: (status) {
              if (status == 'success' || status == 'pending') {
                Navigator.popUntil(
                  context,
                  (route) =>
                      route.settings.name ==
                          StudentPaymentHomeScreen.routeName ||
                      route.isFirst,
                );
              } else {
                Navigator.pop(context);
              }
            },
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;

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
          icon: const Icon(Icons.arrow_back_rounded,
              color: AppColors.backgroundDark),
        ),
        title: Text(
          'Invoice Details',
          style: AppTextStyles.normal700(
              fontSize: 22, color: AppColors.backgroundDark),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  // ── summary card ──────────────────────────────────────
                  _InvoiceSummaryCard(invoice: invoice),
                  // ── partial notice ────────────────────────────────────
                  if (invoice.hasPartialPayment) ...[
                    const SizedBox(height: 10),
                    _PartialPaymentNotice(invoice: invoice),
                  ],
                  // ── paid items button ─────────────────────────────────
                  if (invoice.hasPaidItems) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: _showPaidItems,
                        icon: const Icon(Icons.history_rounded, size: 18),
                        label: const Text('View previously paid items'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFC2410C),
                          side:
                              const BorderSide(color: Color(0xFFF4B39D)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                  // ── payable items ─────────────────────────────────────
                  const SizedBox(height: 18),
                  _PayableItemsSection(
                    items: invoice.outstandingItems,
                    selectedFeeIds: _selectedFeeIds,
                    selectAll: _selectAll,
                    onToggleAll: _toggleSelectAll,
                    onToggleFee: _toggleFee,
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
            // ── action bar ────────────────────────────────────────────
            _ActionBar(
              selectedTotal: _selectedTotal,
              onProceed: _selectedFeeIds.isEmpty ? null : _onProceed,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── summary card ─────────────────────────────────────────────────────────────
class _InvoiceSummaryCard extends StatelessWidget {
  final StudentInvoice invoice;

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
            '${invoice.termFeesText} · ${invoice.sessionText}',
            style: AppTextStyles.normal700(
                fontSize: 16, color: AppColors.backgroundDark),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _AmountPill(
                      label: 'Invoiced', value: formatPaymentAmount(invoice.amount))),
              const SizedBox(width: 8),
              Expanded(
                  child: _AmountPill(
                      label: 'Paid', value: formatPaymentAmount(invoice.amountPaid))),
            ],
          ),
          const SizedBox(height: 8),
          _AmountPill(
              label: 'Balance Due', value: formatPaymentAmount(invoice.amountDue)),
        ],
      ),
    );
  }
}

// ─── amount pill ──────────────────────────────────────────────────────────────
class _AmountPill extends StatelessWidget {
  final String label;
  final String value;

  const _AmountPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: AppTextStyles.normal400(
                  fontSize: 11, color: AppColors.text10Light)),
          const SizedBox(height: 4),
          Text(value,
              style: AppTextStyles.normal700(
                  fontSize: 13, color: AppColors.backgroundDark),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

// ─── partial payment notice ───────────────────────────────────────────────────
class _PartialPaymentNotice extends StatelessWidget {
  final StudentInvoice invoice;

  const _PartialPaymentNotice({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded,
              color: Color(0xFFD97706), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Partial payment of ${formatPaymentAmount(invoice.amountPaid)} has been made. '
              '${formatPaymentAmount(invoice.amountDue)} is still outstanding.',
              style: AppTextStyles.normal400(
                  fontSize: 12, color: Color(0xFF92400E)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── payable items section ────────────────────────────────────────────────────
class _PayableItemsSection extends StatelessWidget {
  final List<InvoiceDetail> items;
  final Set<int> selectedFeeIds;
  final bool selectAll;
  final ValueChanged<bool?> onToggleAll;
  final void Function(int feeId, bool? value) onToggleFee;

  const _PayableItemsSection({
    required this.items,
    required this.selectedFeeIds,
    required this.selectAll,
    required this.onToggleAll,
    required this.onToggleFee,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Select items to pay',
                style: AppTextStyles.normal700(
                    fontSize: 16, color: AppColors.backgroundDark)),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  value: selectAll,
                  onChanged: items.isEmpty ? null : onToggleAll,
                  activeColor: const Color(0xFFE76F51),
                ),
                Text('All',
                    style: AppTextStyles.normal500(
                        fontSize: 13, color: AppColors.backgroundDark)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5EAF3)),
            ),
            child: Text(
              'No outstanding items for this invoice.',
              style: AppTextStyles.normal500(
                  fontSize: 14, color: AppColors.text10Light),
              textAlign: TextAlign.center,
            ),
          )
        else
          ...items.map(
            (fee) => _FeeItemTile(
              fee: fee,
              isSelected: selectedFeeIds.contains(fee.feeId),
              onChanged: (v) => onToggleFee(fee.feeId, v),
            ),
          ),
      ],
    );
  }
}

class _FeeItemTile extends StatelessWidget {
  final InvoiceDetail fee;
  final bool isSelected;
  final ValueChanged<bool?> onChanged;

  const _FeeItemTile({
    required this.fee,
    required this.isSelected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isSelected
                ? const Color(0xFFE76F51).withValues(alpha: 0.40)
                : const Color(0xFFE5EAF3),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(!isSelected),
          splashColor: const Color(0xFFE76F51).withValues(alpha: 0.10),
          highlightColor: const Color(0xFFE76F51).withValues(alpha: 0.04),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Checkbox(
                  value: isSelected,
                  onChanged: onChanged,
                  activeColor: const Color(0xFFE76F51),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    fee.feeName,
                    style: AppTextStyles.normal600(
                        fontSize: 14, color: AppColors.backgroundDark),
                  ),
                ),
                Text(
                  formatPaymentAmount(fee.amount),
                  style: AppTextStyles.normal700(
                      fontSize: 14, color: AppColors.backgroundDark),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── action bar ───────────────────────────────────────────────────────────────
class _ActionBar extends StatelessWidget {
  final double selectedTotal;
  final VoidCallback? onProceed;

  const _ActionBar({required this.selectedTotal, required this.onProceed});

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
                Text('Selected total',
                    style: AppTextStyles.normal600(
                        fontSize: 15, color: AppColors.backgroundDark)),
                Text(
                  formatPaymentAmount(selectedTotal),
                  style: AppTextStyles.normal700(
                      fontSize: 20, color: const Color(0xFFC2410C)),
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
                  disabledBackgroundColor: Colors.grey.shade300,
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text('Proceed to pay',
                    style: AppTextStyles.normal600(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── paid items bottom sheet ──────────────────────────────────────────────────
class _PaidItemsSheet extends StatelessWidget {
  final List<InvoiceDetail> items;

  const _PaidItemsSheet({required this.items});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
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
              'Previously paid items',
              style: AppTextStyles.normal700(
                  fontSize: 20, color: AppColors.backgroundDark),
            ),
            const SizedBox(height: 14),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(item.feeName,
                          style: AppTextStyles.normal500(
                              fontSize: 14,
                              color: AppColors.backgroundDark)),
                    ),
                    Text(formatPaymentAmount(item.amount),
                        style: AppTextStyles.normal700(
                            fontSize: 14,
                            color: AppColors.backgroundDark)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── email confirmation sheet ─────────────────────────────────────────────────
class _EmailConfirmSheet extends StatefulWidget {
  final double selectedTotal;
  final String? cachedEmail;
  final Future<void> Function(String email) onConfirm;

  const _EmailConfirmSheet({
    required this.selectedTotal,
    required this.onConfirm,
    this.cachedEmail,
  });

  @override
  State<_EmailConfirmSheet> createState() => _EmailConfirmSheetState();
}

class _EmailConfirmSheetState extends State<_EmailConfirmSheet> {
  final _emailCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  bool _showForm = false;

  @override
  void initState() {
    super.initState();
    _showForm = widget.cachedEmail == null;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCached() async {
    setState(() => _loading = true);
    try {
      await widget.onConfirm(widget.cachedEmail!);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitNew() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || email != _confirmCtrl.text.trim()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Emails do not match.')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await widget.onConfirm(email);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _dragHandle() => Center(
        child: Container(
          width: 42,
          height: 4,
          decoration: BoxDecoration(
            color: const Color(0xFFD9E1EE),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _dragHandle(),
          const SizedBox(height: 16),
          if (!_showForm) ..._cachedView() else ..._formView(),
        ],
      ),
    );
  }

  List<Widget> _cachedView() => [
        Text('Ready to Pay',
            style: AppTextStyles.normal700(
                fontSize: 18, color: AppColors.backgroundDark)),
        const SizedBox(height: 4),
        Text(
          'Paying ${formatPaymentAmount(widget.selectedTotal)}',
          style: AppTextStyles.normal400(
              fontSize: 13, color: AppColors.text10Light),
        ),
        const SizedBox(height: 20),
        Text('Payment receipt will be sent to:',
            style: AppTextStyles.normal500(
                fontSize: 13, color: AppColors.text10Light)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F4FF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBFD0FF)),
          ),
          child: Row(
            children: [
              const Icon(Icons.email_outlined,
                  size: 18, color: Color(0xFF2F55DD)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.cachedEmail!,
                  style: AppTextStyles.normal600(
                      fontSize: 14, color: AppColors.backgroundDark),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _loading ? null : _submitCached,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2F55DD),
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : Text('Proceed to Pay',
                    style: AppTextStyles.normal600(
                        fontSize: 16, color: Colors.white)),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed:
                _loading ? null : () => setState(() => _showForm = true),
            child: Text(
              'Use a different email',
              style: AppTextStyles.normal500(
                  fontSize: 14, color: const Color(0xFF2F55DD)),
            ),
          ),
        ),
      ];

  List<Widget> _formView() => [
        Row(
          children: [
            if (widget.cachedEmail != null) ...[
              GestureDetector(
                onTap: () => setState(() => _showForm = false),
                child: const Icon(Icons.arrow_back_rounded,
                    size: 20, color: AppColors.backgroundDark),
              ),
              const SizedBox(width: 8),
            ],
            Text(
              widget.cachedEmail != null
                  ? 'Change Email'
                  : 'Confirm Identity',
              style: AppTextStyles.normal700(
                  fontSize: 18, color: AppColors.backgroundDark),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'You are paying ${formatPaymentAmount(widget.selectedTotal)}',
          style: AppTextStyles.normal400(
              fontSize: 13, color: AppColors.text10Light),
        ),
        const SizedBox(height: 16),
        Text('Email address',
            style: AppTextStyles.normal500(
                fontSize: 13, color: AppColors.backgroundDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'Enter your email',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 12),
        Text('Confirm email address',
            style: AppTextStyles.normal500(
                fontSize: 13, color: AppColors.backgroundDark)),
        const SizedBox(height: 6),
        TextField(
          controller: _confirmCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: 'Re-enter your email',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _loading ? null : _submitNew,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2F55DD),
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : Text('Save & Proceed',
                    style: AppTextStyles.normal600(
                        fontSize: 16, color: Colors.white)),
          ),
        ),
      ];
}
