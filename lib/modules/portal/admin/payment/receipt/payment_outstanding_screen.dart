import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/student_outstanding_invoices_screen.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/invoice_details_screen.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/paid_invoice_class_sheet.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/widgets/payment_received_search_field.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';
import 'package:linkschool/modules/portal/providers/admin/payment/payment_provider.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

class PaymentOutstandingScreen extends StatefulWidget {
  final int levelId;
  final int classId;
  final String levelName;
  final String className;
  final String title;

  const PaymentOutstandingScreen({
    super.key,
    required this.levelId,
    required this.classId,
    required this.levelName,
    required this.className,
    this.title = 'Outstanding payments',
  });

  @override
  State<PaymentOutstandingScreen> createState() =>
      _PaymentOutstandingScreenState();
}

class _PaymentOutstandingScreenState extends State<PaymentOutstandingScreen> {
  final _provider = locator<AdminPaymentProvider>();

  String _selectedClass = '';
  String _searchQuery = '';
  List<PaymentUnpaidStudent> _students = [];
  PaymentUnpaidInvoiceStats _stats = const PaymentUnpaidInvoiceStats(
    totalAmount: 0,
    totalAmountPaid: 0,
    totalAmountDue: 0,
    invoiceCount: 0,
    studentCount: 0,
  );
  bool _isLoading = true;
  late int _currentClassId;

  @override
  void initState() {
    super.initState();
    _currentClassId = widget.classId;
    _selectedClass = widget.className;
    _loadUnpaidInvoices();
  }

  Future<void> _loadUnpaidInvoices() async {
    setState(() => _isLoading = true);

    try {
      final result = await _provider.fetchUnpaidInvoicesResult(
        widget.levelId,
        _currentClassId,
      );
      if (!mounted) return;
      setState(() {
        _students = result.students;
        _stats = result.stats;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  List<PaymentUnpaidStudent> get _filteredStudents {
    return _students
        .where((student) =>
            student.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  void _showClassSelectionOverlay() {
    final classes = _provider.getClassesForLevel(widget.levelId);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return PaidInvoiceClassSheet(
          levelName: widget.levelName,
          classes: classes,
          onSelected: (classModel) {
            Navigator.pop(context);
            setState(() {
              _currentClassId = classModel.id;
              _selectedClass = classModel.className;
            });
            _loadUnpaidInvoices();
          },
        );
      },
    );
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
          widget.title,
          style: AppTextStyles.normal700(
            fontSize: 22,
            color: AppColors.backgroundDark,
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFE76F51),
          onRefresh: _loadUnpaidInvoices,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _OutstandingHeader(
                      levelName: widget.levelName,
                      className: _selectedClass,
                      stats: _stats,
                      onChangeClass: _showClassSelectionOverlay,
                    ),
                    const SizedBox(height: 14),
                    PaymentReceivedSearchField(
                      onChanged: (value) =>
                          setState(() => _searchQuery = value),
                    ),
                    const SizedBox(height: 14),
                    if (_filteredStudents.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: Center(
                          child: Text('No outstanding payments found'),
                        ),
                      )
                    else
                      ..._filteredStudents.map(
                        (student) => _OutstandingStudentTile(
                          student: student,
                          className: _provider.getClassName(student.classId) ??
                              'Unknown Class',
                          onTap: () => _openStudentPayment(student),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }

  void _openStudentPayment(PaymentUnpaidStudent student) {
    if (student.invoices.length > 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              StudentOutstandingInvoicesScreen(student: student),
        ),
      );
      return;
    }

    if (student.invoices.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InvoiceDetailsScreen(
          student: student,
          invoice: student.invoices.first,
        ),
      ),
    );
  }
}

class _OutstandingHeader extends StatelessWidget {
  final String levelName;
  final String className;
  final PaymentUnpaidInvoiceStats stats;
  final VoidCallback onChangeClass;

  const _OutstandingHeader({
    required this.levelName,
    required this.className,
    required this.stats,
    required this.onChangeClass,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onChangeClass,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF1D8CA)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.class_outlined,
                  color: Color(0xFFE76F51),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '$levelName / $className',
                    style: AppTextStyles.normal600(
                      fontSize: 14,
                      color: AppColors.backgroundDark,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.text10Light,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _OutstandingSummaryCard(
                title: 'Invoiced',
                value: formatPaymentAmount(stats.totalAmount),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _OutstandingSummaryCard(
                title: 'Paid',
                value: formatPaymentAmount(stats.totalAmountPaid),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _OutstandingSummaryCard(
                title: 'Due',
                value: formatPaymentAmount(stats.totalAmountDue),
                emphasized: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _OutstandingSummaryCard(
                title: 'Students',
                value: stats.studentCount.toString(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OutstandingSummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final bool emphasized;

  const _OutstandingSummaryCard({
    required this.title,
    required this.value,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: emphasized ? const Color(0xFFFFEFE8) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: emphasized ? const Color(0xFFF4B39D) : const Color(0xFFF1D8CA),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.normal500(
              fontSize: 12,
              color: AppColors.text10Light,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.normal700(
              fontSize: 17,
              color: emphasized
                  ? const Color(0xFFC2410C)
                  : AppColors.backgroundDark,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _OutstandingStudentTile extends StatelessWidget {
  final PaymentUnpaidStudent student;
  final String className;
  final VoidCallback onTap;

  const _OutstandingStudentTile({
    required this.student,
    required this.className,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isPartial = student.hasPartialPayment;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color:
                isPartial ? const Color(0xFFF4B39D) : const Color(0xFFF1D8CA),
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE76F51).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.receipt_long_outlined,
                    color: Color(0xFFE76F51),
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.name,
                        style: AppTextStyles.normal600(
                          fontSize: 15,
                          color: AppColors.backgroundDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${student.regNo} • $className',
                        style: AppTextStyles.normal400(
                          fontSize: 12,
                          color: AppColors.text10Light,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatPaymentAmount(student.amountDue),
                      style: AppTextStyles.normal700(
                        fontSize: 14,
                        color: const Color(0xFFC2410C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Due',
                      style: AppTextStyles.normal400(
                        fontSize: 11,
                        color: AppColors.text10Light,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (isPartial) ...[
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4ED),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: Color(0xFFC2410C),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Partial payment: paid ${formatPaymentAmount(student.amountPaid)}, balance ${formatPaymentAmount(student.amountDue)}',
                        style: AppTextStyles.normal500(
                          fontSize: 12,
                          color: const Color(0xFFC2410C),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
