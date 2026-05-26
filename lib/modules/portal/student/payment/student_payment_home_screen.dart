import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:linkschool/modules/auth/provider/auth_provider.dart';
import 'package:linkschool/modules/portal/model/student/payment_model.dart';
import 'package:linkschool/modules/portal/providers/student/payment_provider.dart';
import 'package:linkschool/modules/portal/student/payment/see_all_payments.dart';
import 'package:provider/provider.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';
import 'package:linkschool/modules/common/widgets/portal/student/student_customized_appbar.dart';
import 'package:linkschool/modules/portal/student/payment/student_reciept_dialog.dart';
import 'package:linkschool/modules/portal/student/payment/student_view_detail_payment.dart';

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
  late double opacity;

  String _formatAmount(double amount) {
    return amount.toStringAsFixed(2).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }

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
    _refreshData();
    super.didPopNext();
  }

  Future<void> _refreshData() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await Provider.of<InvoiceProvider>(context, listen: false)
        .fetchInvoiceData(auth.user!.id);
    if (mounted) setState(() => _currentCardIndex = 0);
  }

  void _navigateToViewDetailDialog(Invoice invoice) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StudentViewDetailPaymentDialog(invoice: invoice),
      ),
    );
  }

  void _showReceiptDialog(Payment payment) {
    showDialog(
      context: context,
      builder: (context) => StudentRecieptDialog(payment: payment),
    );
  }

  Widget _buildEmptyStateCard() {
    return const Padding(
      padding: EdgeInsets.all(16.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.credit_card_off_rounded, size: 48, color: Colors.white),
          SizedBox(height: 10),
          Text(
            'No Fees Due',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white),
          ),
          SizedBox(height: 2),
          Text(
            "You don't have any pending payments at this time",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.white),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final invoiceProvider = Provider.of<InvoiceProvider>(context);
    final brightness = Theme.of(context).brightness;
    opacity = brightness == Brightness.light ? 0.1 : 0.15;

    final studentName = auth.user!.name;

    final invoices = (invoiceProvider.invoices?.isEmpty ?? true)
        ? [Invoice(id: 0, details: [], amount: 0.0, year: '', term: null)]
        : invoiceProvider.invoices!;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomStudentAppBar(
        title: 'Welcome',
        subtitle: studentName,
        showNotification: false,
        showSettings: false,
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (invoiceProvider.isLoading)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (invoiceProvider.error != null)
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Error: ${invoiceProvider.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                )
              else ...[
                CarouselSlider(
                  options: CarouselOptions(
                    height: 180,
                    viewportFraction: 0.93,
                    enableInfiniteScroll: invoices.length > 1,
                    autoPlay: invoices.length > 1,
                    onPageChanged: (index, _) =>
                        setState(() => _currentCardIndex = index),
                  ),
                  items: invoices.map((invoice) {
                    return Builder(
                      builder: (context) {
                        final isEmptyState =
                            invoice.id == 0 && invoice.amount == 0.0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8.0, vertical: 10.0),
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: AppColors.eLearningBtnColor1,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: isEmptyState
                                  ? [
                                      BoxShadow(
                                        color:
                                            Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      )
                                    ]
                                  : null,
                            ),
                            child: isEmptyState
                                ? _buildEmptyStateCard()
                                : Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 7.0, horizontal: 8.0),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '${invoice.year} ${invoice.termName} Fees',
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16),
                                            ),
                                            const SizedBox(height: 25),
                                            Row(
                                              children: [
                                                const NairaSvgIcon(
                                                    color: Colors.white,
                                                    size: 25),
                                                Text(
                                                  _formatAmount(invoice.amount),
                                                  style:
                                                      AppTextStyles.normal710(
                                                    fontSize: 27,
                                                    color: AppColors
                                                        .backgroundLight,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(top: 30),
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  const Color.fromRGBO(
                                                      198, 210, 255, 1),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 20,
                                                      vertical: 12),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              elevation: 0,
                                            ),
                                            onPressed: () =>
                                                _navigateToViewDetailDialog(
                                                    invoice),
                                            child: Text(
                                              'Pay Now',
                                              style: AppTextStyles.normal500(
                                                fontSize: 14,
                                                color:
                                                    AppColors.paymentTxtColor1,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
                if (invoices.length > 1 ||
                    (invoices.length == 1 && invoices[0].amount > 0))
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: invoices.asMap().keys.map((index) {
                      if (invoices.length == 1 && invoices[0].amount == 0.0) {
                        return const SizedBox.shrink();
                      }
                      return Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _currentCardIndex == index
                              ? const Color.fromRGBO(33, 150, 243, 1)
                              : const Color.fromRGBO(224, 224, 224, 1),
                        ),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 10),
              ],
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Payment History',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PaymentHistorySeeAllScreen(
                              payments: invoiceProvider.payments ?? []),
                        ),
                      ),
                      child: const Text('See all'),
                    ),
                  ],
                ),
              ),
              if (invoiceProvider.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (invoiceProvider.error != null)
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Error: ${invoiceProvider.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                )
              else if (invoiceProvider.payments == null ||
                  invoiceProvider.payments!.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('No payment history available'),
                )
              else
                Column(
                  children: (invoiceProvider.payments!
                        ..sort((a, b) => b.date.compareTo(a.date)))
                      .take(10)
                      .toList()
                      .asMap()
                      .entries
                      .map((entry) => Column(
                            children: [
                              PaymentHistoryItem(
                                payment: entry.value,
                                onTap: () => _showReceiptDialog(entry.value),
                              ),
                              if (entry.key != 9 &&
                                  entry.key !=
                                      (invoiceProvider.payments!.length - 1))
                                const Divider(
                                    color: Colors.grey,
                                    thickness: 0.5,
                                    height: 1),
                            ],
                          ))
                      .toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class PaymentHistoryItem extends StatelessWidget {
  final Payment payment;
  final VoidCallback onTap;

  const PaymentHistoryItem({
    super.key,
    required this.payment,
    required this.onTap,
  });

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatAmount(double amount) {
    return amount.toStringAsFixed(2).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.paymentBtnColor1,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: SvgPicture.asset(
              'assets/icons/e_learning/receipt_list_icon.svg',
              width: 24,
              height: 24,
              colorFilter:
                  const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            ),
          ),
        ),
        title: Text(
          '${payment.year} ${payment.termName} Fees',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          _formatDate(payment.date),
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const NairaSvgIcon(
                    color: AppColors.paymentTxtColor5, size: 16),
                const SizedBox(width: 2),
                Text(
                  _formatAmount(payment.amount),
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const Text(
              'Paid',
              style: TextStyle(color: Colors.green, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}
