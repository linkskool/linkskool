import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:linkschool/modules/auth/provider/auth_provider.dart';
import 'package:linkschool/modules/portal/model/student/payment_model.dart';
import 'package:linkschool/modules/portal/providers/student/payment_provider.dart';
import 'package:linkschool/modules/portal/student/payment/student_view_detail_payment.dart';
import 'package:provider/provider.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/student/student_customized_appbar.dart';

final RouteObserver<PageRoute> routeObserver = RouteObserver<PageRoute>();

String _fmt(double amount) {
  final isNegative = amount < 0;
  final parts = amount.abs().toStringAsFixed(2).split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (m) => ',',
  );
  return '${isNegative ? '-' : ''}₦$whole.${parts.last}';
}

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      Provider.of<InvoiceProvider>(context, listen: false)
          .fetchInvoiceData(auth.user!.id);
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

  Future<void> _refresh() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await Provider.of<InvoiceProvider>(context, listen: false)
        .fetchInvoiceData(auth.user!.id);
    if (mounted) setState(() => _currentCardIndex = 0);
  }

  void _openInvoiceDetails(StudentInvoice invoice) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentViewDetailPaymentDialog(invoice: invoice),
      ),
    );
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
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 3),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
            _fmt(invoice.amountDue),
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
                        backgroundColor: Colors.white.withValues(alpha: 0.25),
                        valueColor:
                            const AlwaysStoppedAnimation<Color>(Colors.white),
                        minHeight: 5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_fmt(invoice.amountPaid)} paid of ${_fmt(invoice.amount)}',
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
