import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:linkschool/modules/providers/admin/payment/payment_provider.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

import '../../../common/app_colors.dart';
import '../../../common/text_styles.dart';
import '../../../common/widgets/portal/profile/naira_icon.dart';
import '../../../model/admin/payment_model.dart';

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
  String? selectedClass;
  String searchQuery = '';
  List<PaymentPaidInvoice> _paidInvoices = [];
  PaymentPaidInvoiceStats _stats =
      const PaymentPaidInvoiceStats(totalAmount: 0, count: 0);
  bool _isLoading = true;
  late int _currentLevelId;
  late int _currentClassId;

  final _provider = locator<AdminPaymentProvider>();

  @override
  void initState() {
    super.initState();
    _currentLevelId = widget.levelId;
    _currentClassId = widget.classId;
    selectedClass = widget.className;
    _loadPaidInvoices();
  }

  Future<void> _loadPaidInvoices() async {
    setState(() => _isLoading = true);
    try {
      final result = await _provider.fetchPaidInvoices(
        _currentLevelId,
        _currentClassId,
      );
      if (!mounted) return;
      setState(() {
        _paidInvoices = result.invoices;
        _stats = result.stats;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Map<String, List<PaymentPaidInvoice>> get groupedInvoices {
    final filtered = _paidInvoices.where((invoice) {
      return invoice.name.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();

    final Map<String, List<PaymentPaidInvoice>> grouped = {};
    for (final invoice in filtered) {
      final key = '${invoice.name}_${invoice.regNo}';
      grouped.putIfAbsent(key, () => []).add(invoice);
    }
    return grouped;
  }

  void _showClassSelectionOverlay() {
    final classes = _provider.getClassesForLevel(_currentLevelId);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return _PaidInvoiceClassSheet(
          levelName: widget.levelName,
          classes: classes,
          onSelected: (classModel) {
            Navigator.pop(context);
            setState(() {
              _currentClassId = classModel.id;
              selectedClass = classModel.className;
            });
            _loadPaidInvoices();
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
          onRefresh: _loadPaidInvoices,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 14),
                    _buildSearchField(),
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
                        return _buildStudentItem(
                          context,
                          firstInvoice,
                          totalAmount,
                          studentInvoices,
                        );
                      }),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _showClassSelectionOverlay,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5EAF3)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.class_outlined,
                  color: AppColors.eLearningBtnColor1,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${widget.levelName} / ${selectedClass ?? widget.className}',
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
              child: _buildSummaryCard(
                title: 'Total received',
                value: _formatAmount(_stats.totalAmount),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildSummaryCard(
                title: 'Transactions',
                value: _stats.count.toString(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard({required String title, required String value}) {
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
              fontSize: 18,
              color: AppColors.backgroundDark,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      onChanged: (value) => setState(() => searchQuery = value),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search student name',
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.text10Light,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE5EAF3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.eLearningBtnColor1),
        ),
      ),
    );
  }

  Widget _buildStudentItem(BuildContext context, PaymentPaidInvoice invoice,
      double totalAmount, List<PaymentPaidInvoice> allInvoices) {
    final className =
        _provider.getClassName(invoice.classId) ?? 'Unknown Class';

    return InkWell(
      onTap: () => _openReceipt(context, allInvoices.first),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE5EAF3)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.eLearningBtnColor1.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/profile/payment_icon.svg',
                  width: 20,
                  height: 20,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    invoice.name,
                    style: AppTextStyles.normal600(
                      fontSize: 15,
                      color: AppColors.backgroundDark,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${invoice.regNo} • $className',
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
                  _formatAmount(totalAmount),
                  style: AppTextStyles.normal700(
                    fontSize: 14,
                    color: AppColors.backgroundDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  invoice.date,
                  style: AppTextStyles.normal400(
                    fontSize: 11,
                    color: AppColors.text10Light,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openReceipt(
    BuildContext context,
    PaymentPaidInvoice invoice,
  ) async {
    try {
      await _provider.fetchReceipt(invoice.id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(content: Text('Unable to load receipt: $e')),
      );
      return;
    }

    if (!mounted) return;
    _showReceiptOverlay(this.context, invoice);
  }

  void _showReceiptOverlay(BuildContext context, PaymentPaidInvoice invoice) {
    final levelName =
        _provider.getLevelName(invoice.levelId) ?? 'Unknown Level';
    final className =
        _provider.getClassName(invoice.classId) ?? 'Unknown Class';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (BuildContext context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.5,
          expand: false,
          builder: (_, controller) {
            return SingleChildScrollView(
              controller: controller,
              child: Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2.5)),
                    ),
                    const SizedBox(height: 24),
                    invoice.status == 1
                        ? SvgPicture.asset(
                            'assets/icons/profile/success_receipt_icon.svg',
                            width: 80,
                            height: 80)
                        : SvgPicture.asset(
                            'assets/icons/profile/failed_receipt_icon.svg',
                            width: 80,
                            height: 80),
                    const SizedBox(height: 16),
                    Text(invoice.termText,
                        style: AppTextStyles.normal600(
                            fontSize: 20,
                            color: const Color.fromRGBO(47, 85, 221, 1))),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const NairaSvgIcon(color: AppColors.paymentTxtColor2),
                        const SizedBox(width: 4),
                        Text(invoice.amount.toStringAsFixed(2),
                            style: AppTextStyles.normal700(
                                fontSize: 24,
                                color: AppColors.paymentTxtColor2)),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8)),
                      child: Column(
                        children: [
                          _buildReceiptRow('Date', invoice.date),
                          _buildReceiptRow('Name', invoice.name),
                          _buildReceiptRow('Level', levelName),
                          _buildReceiptRow('Class', className),
                          _buildReceiptRow(
                              'Registration Number', invoice.regNo),
                          _buildReceiptRow('Session', invoice.sessionText),
                          _buildReceiptRow('Term', invoice.termFeesText),
                          _buildReceiptRow(
                              'Reference Number', invoice.reference),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromRGBO(47, 85, 221, 1),
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10.0)),
                        ),
                        child: Text('Close',
                            style: AppTextStyles.normal500(
                                fontSize: 18,
                                color: AppColors.backgroundLight)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildReceiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: AppTextStyles.normal500(
                  fontSize: 14, color: Colors.grey[600]!)),
          Text(value,
              style: AppTextStyles.normal600(
                  fontSize: 14, color: AppColors.backgroundDark)),
        ],
      ),
    );
  }

  String _formatAmount(double amount) {
    final value = amount.toStringAsFixed(2);
    final parts = value.split('.');
    final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
    return '₦$whole.${parts.last}';
  }
}

class _PaidInvoiceClassSheet extends StatelessWidget {
  final String levelName;
  final List<PaymentClass> classes;
  final ValueChanged<PaymentClass> onSelected;

  const _PaidInvoiceClassSheet({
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
