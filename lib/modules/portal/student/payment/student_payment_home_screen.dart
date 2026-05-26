import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/auth/provider/auth_provider.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/utils/payment_amount_formatter.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';
import 'package:linkschool/modules/portal/model/admin/payment/payment_receipt_data.dart';
import 'package:linkschool/modules/portal/model/student/payment_model.dart';
import 'package:linkschool/modules/portal/providers/student/payment_provider.dart';
import 'package:linkschool/modules/portal/student/payment/student_payment_history.dart';
import 'package:linkschool/modules/portal/student/payment/student_view_detail_payment.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/payment_receipt_screen.dart';
import 'package:provider/provider.dart';
import 'package:linkschool/modules/common/widgets/portal/student/student_customized_appbar.dart';

final RouteObserver<PageRoute> routeObserver = RouteObserver<PageRoute>();

class StudentPaymentHomeScreen extends StatefulWidget {
  static const String routeName = '/student_payment_home';
  final VoidCallback logout;

  const StudentPaymentHomeScreen({
    super.key,
    required this.logout,
  });

  @override
  State<StudentPaymentHomeScreen> createState() =>
      _StudentPaymentHomeScreenState();
}

class _StudentPaymentHomeScreenState extends State<StudentPaymentHomeScreen>
    with RouteAware {
  int _currentCardIndex = 0;
  final _currencyFormatter = NumberFormat('#,##0.00');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchAll();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)! as PageRoute);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPopNext() {
    _refresh();
    super.didPopNext();
  }

  void _fetchAll() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user!;
    final year = int.parse(user.settings.year);
    final term = user.settings.term;

    Provider.of<InvoiceProvider>(context, listen: false)
        .fetchInvoiceData(user.id);

    Provider.of<PaymentHistoryProvider>(context, listen: false).fetchHistory(
      studentId: user.id,
      year: year,
      term: term,
    );
  }

  Future<void> _refresh() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user!;
    final year = int.parse(user.settings.year);
    final term = user.settings.term;

    await Future.wait([
      Provider.of<InvoiceProvider>(context, listen: false)
          .fetchInvoiceData(user.id),
      Provider.of<PaymentHistoryProvider>(context, listen: false).fetchHistory(
        studentId: user.id,
        year: year,
        term: term,
      ),
    ]);
    if (mounted) setState(() => _currentCardIndex = 0);
  }

  void _openInvoiceDetails(StudentInvoice invoice) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentViewDetailPaymentDialog(invoice: invoice),
      ),
    );
  }

  Future<void> _openReceipt(PaymentHistoryItem item) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Color(0xFF2F55DD)),
      ),
    );

    try {
      final historyProvider =
          Provider.of<PaymentHistoryProvider>(context, listen: false);
      final raw = await historyProvider.fetchReceipt(item.id);

      if (!mounted) return;
      Navigator.pop(context); // close loader

      if (raw == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receipt not available')),
        );
        return;
      }

      final receiptData = PaymentReceiptData.fromJson(raw);
      final userBox = Hive.box('userData');
      final className = userBox.get('class_name') as String? ?? '';

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentReceiptScreen(
            receiptData: receiptData,
            levelName: '',
            className: className,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load receipt: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final invoiceProvider = Provider.of<InvoiceProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: CustomStudentAppBar(
        title: 'Welcome',
        subtitle: auth.user!.name,
        showNotification: false,
        showSettings: false,
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Outstanding Fees ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Outstanding Fees',
                    style: AppTextStyles.normal700(
                      fontSize: 18,
                      color: AppColors.backgroundDark,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (invoiceProvider.isLoading)
                  const SizedBox(
                    height: 200,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (invoiceProvider.error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _ErrorCard(message: invoiceProvider.error!),
                  )
                else if (invoiceProvider.invoices.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: _AllPaidCard(),
                  )
                else ...[
                  CarouselSlider(
                    options: CarouselOptions(
                      height: 210,
                      viewportFraction: 0.92,
                      enableInfiniteScroll:
                          invoiceProvider.invoices.length > 1,
                      autoPlay: false,
                      onPageChanged: (index, _) =>
                          setState(() => _currentCardIndex = index),
                    ),
                    items: invoiceProvider.invoices
                        .map((invoice) => _InvoiceCard(
                              invoice: invoice,
                              onPayNow: () => _openInvoiceDetails(invoice),
                            ))
                        .toList(),
                  ),
                  if (invoiceProvider.invoices.length > 1) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: invoiceProvider.invoices
                          .asMap()
                          .keys
                          .map((index) => Container(
                                width: _currentCardIndex == index ? 20 : 8,
                                height: 8,
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 3),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: _currentCardIndex == index
                                      ? AppColors.eLearningBtnColor1
                                      : const Color(0xFFD0D5DD),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ],
                // ── Payment History ───────────────────────────────────────
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Payment History',
                    style: AppTextStyles.normal700(
                      fontSize: 18,
                      color: AppColors.backgroundDark,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Consumer<PaymentHistoryProvider>(
                  builder: (_, historyProvider, __) {
                    if (historyProvider.isLoading &&
                        historyProvider.items.isEmpty) {
                      return const SizedBox(
                        height: 120,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (historyProvider.error != null &&
                        historyProvider.items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _ErrorCard(message: historyProvider.error!),
                      );
                    }

                    if (historyProvider.items.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: _EmptyHistoryCard(),
                      );
                    }

                    final preview = historyProvider.items.take(3).toList();
                    final hasMore = historyProvider.items.length > 3 ||
                        historyProvider.hasMore;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...preview.map(
                          (item) => Padding(
                            padding:
                                const EdgeInsets.fromLTRB(16, 0, 16, 10),
                            child: _HistoryTile(
                              item: item,
                              currencyFormatter: _currencyFormatter,
                              onTap: () => _openReceipt(item),
                            ),
                          ),
                        ),
                        if (hasMore)
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(16, 4, 16, 0),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        const StudentPaymentHistoryScreen(),
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor:
                                      AppColors.eLearningBtnColor1,
                                  side: BorderSide(
                                    color: AppColors.eLearningBtnColor1
                                        .withValues(alpha: 0.28),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 13),
                                ),
                                child: Text(
                                  'See all transactions',
                                  style: AppTextStyles.normal700(
                                    fontSize: 14,
                                    color: AppColors.eLearningBtnColor1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Invoice card (outstanding carousel) ─────────────────────────────────────
class _InvoiceCard extends StatelessWidget {
  final StudentInvoice invoice;
  final VoidCallback onPayNow;

  const _InvoiceCard({required this.invoice, required this.onPayNow});

  @override
  Widget build(BuildContext context) {
    final progress =
        invoice.amount > 0 ? invoice.amountPaid / invoice.amount : 0.0;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2F55DD), Color(0xFF4B7BF5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2F55DD).withValues(alpha: 0.30),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    invoice.termFeesText,
                    style: AppTextStyles.normal600(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    invoice.sessionText,
                    style: AppTextStyles.normal400(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
              _StatusChip(invoice: invoice),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Balance Due',
            style: AppTextStyles.normal400(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.70),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatPaymentAmount(invoice.amountDue),
            style: AppTextStyles.normal700(
              fontSize: 28,
              color: Colors.white,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        backgroundColor:
                            Colors.white.withValues(alpha: 0.25),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white),
                        minHeight: 5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatPaymentAmount(invoice.amountPaid)} paid of ${formatPaymentAmount(invoice.amount)}',
                      style: AppTextStyles.normal400(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (!invoice.isPaid)
                ElevatedButton(
                  onPressed: onPayNow,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF2F55DD),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    textStyle: AppTextStyles.normal600(fontSize: 13),
                  ),
                  child: const Text('Pay Now'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final StudentInvoice invoice;

  const _StatusChip({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final label = invoice.isPaid
        ? 'Paid'
        : invoice.hasPartialPayment
            ? 'Partial'
            : 'Unpaid';

    final color = invoice.isPaid
        ? const Color(0xFF22C55E)
        : invoice.hasPartialPayment
            ? const Color(0xFFF59E0B)
            : const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: AppTextStyles.normal600(fontSize: 11, color: color),
      ),
    );
  }
}

// ─── History tile ─────────────────────────────────────────────────────────────
class _HistoryTile extends StatelessWidget {
  final PaymentHistoryItem item;
  final NumberFormat currencyFormatter;
  final VoidCallback onTap;

  const _HistoryTile({
    required this.item,
    required this.currencyFormatter,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF16A34A);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.text10Light.withValues(alpha: 0.08),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.south_west_rounded,
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.feeName.isNotEmpty
                            ? item.feeName
                            : item.reference,
                        style: AppTextStyles.normal700(
                          fontSize: 14,
                          color: AppColors.backgroundDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 5,
                        children: [
                          if (item.paymentDate.isNotEmpty)
                            _MetaPill(
                              icon: Icons.calendar_month_rounded,
                              label: _formatDate(item.paymentDate),
                            ),
                          if (item.termLabel.isNotEmpty)
                            _MetaPill(
                              icon: Icons.school_rounded,
                              label: item.termLabel,
                            ),
                          if (item.reference.isNotEmpty)
                            _MetaPill(
                              icon: Icons.receipt_outlined,
                              label: item.reference,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Payment',
                      style: AppTextStyles.normal600(
                        fontSize: 11,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const NairaSvgIcon(color: color),
                        const SizedBox(width: 2),
                        Text(
                          currencyFormatter.format(item.amount),
                          style: AppTextStyles.normal700(
                            fontSize: 14,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(String value) {
    try {
      return DateFormat('MMM d, yyyy').format(DateTime.parse(value));
    } catch (_) {
      return value;
    }
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.text10Light),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.normal500(
            fontSize: 11,
            color: AppColors.text10Light,
          ),
        ),
      ],
    );
  }
}

// ─── Empty / all-paid / error states ─────────────────────────────────────────
class _AllPaidCard extends StatelessWidget {
  const _AllPaidCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle_rounded,
              color: Color(0xFF22C55E), size: 48),
          const SizedBox(height: 10),
          Text(
            'All fees are up to date',
            style: AppTextStyles.normal700(
                fontSize: 16, color: AppColors.backgroundDark),
          ),
          const SizedBox(height: 4),
          Text(
            "You don't have any outstanding payments",
            style: AppTextStyles.normal400(
                fontSize: 13, color: AppColors.text10Light),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _EmptyHistoryCard extends StatelessWidget {
  const _EmptyHistoryCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.receipt_long_outlined,
              color: AppColors.text10Light, size: 42),
          const SizedBox(height: 10),
          Text(
            'No payment history',
            style: AppTextStyles.normal700(
                fontSize: 15, color: AppColors.backgroundDark),
          ),
          const SizedBox(height: 4),
          Text(
            'Payments you make will appear here.',
            style: AppTextStyles.normal400(
                fontSize: 13, color: AppColors.text10Light),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;

  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFCDD2)),
      ),
      child: Text(
        message,
        style: AppTextStyles.normal400(
            fontSize: 13, color: const Color(0xFFB91C1C)),
      ),
    );
  }
}
