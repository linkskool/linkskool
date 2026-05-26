import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/auth/provider/auth_provider.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/payment_receipt_screen.dart';
import 'package:linkschool/modules/portal/model/admin/payment/payment_receipt_data.dart';
import 'package:linkschool/modules/portal/model/student/payment_model.dart';
import 'package:linkschool/modules/portal/providers/student/payment_provider.dart';
import 'package:provider/provider.dart';

class StudentPaymentHistoryScreen extends StatefulWidget {
  const StudentPaymentHistoryScreen({super.key});

  @override
  State<StudentPaymentHistoryScreen> createState() =>
      _StudentPaymentHistoryScreenState();
}

class _StudentPaymentHistoryScreenState
    extends State<StudentPaymentHistoryScreen> {
  final _currencyFormatter = NumberFormat('#,##0.00');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final user = auth.user!;
      Provider.of<PaymentHistoryProvider>(context, listen: false).fetchHistory(
        studentId: user.id,
        year: int.parse(user.settings.year),
        term: user.settings.term,
      );
    });
  }

  Future<void> _refresh() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user!;
    await Provider.of<PaymentHistoryProvider>(context, listen: false)
        .fetchHistory(
      studentId: user.id,
      year: int.parse(user.settings.year),
      term: user.settings.term,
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
      final provider =
          Provider.of<PaymentHistoryProvider>(context, listen: false);
      final raw = await provider.fetchReceipt(item.id);

      if (!mounted) return;
      Navigator.pop(context);

      if (raw == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receipt not available')),
        );
        return;
      }

      final receiptData = PaymentReceiptData.fromJson(raw);
      final className =
          Hive.box('userData').get('class_name') as String? ?? '';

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
    return Consumer<PaymentHistoryProvider>(
      builder: (_, provider, __) {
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
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded,
                  color: AppColors.backgroundDark),
            ),
            title: Text(
              'Payment History',
              style: AppTextStyles.normal700(
                  fontSize: 22, color: AppColors.backgroundDark),
            ),
          ),
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.eLearningBtnColor1,
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (provider.isLoading && provider.items.isEmpty)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (provider.error != null && provider.items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        icon: Icons.error_outline_rounded,
                        title: 'Unable to load history',
                        message: provider.error!,
                      ),
                    )
                  else if (provider.items.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No payment history',
                        message: 'Payments you make will appear here.',
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      sliver: SliverList.builder(
                        itemCount: provider.items.length + 1,
                        itemBuilder: (context, index) {
                          if (index == provider.items.length) {
                            return _LoadMoreButton(
                              hasMore: provider.hasMore,
                              isLoading: provider.isLoading,
                              onPressed: () {
                                final auth = Provider.of<AuthProvider>(
                                    context,
                                    listen: false);
                                provider.loadMore(
                                  studentId: auth.user!.id,
                                  year: int.parse(auth.user!.settings.year),
                                  term: auth.user!.settings.term,
                                );
                              },
                            );
                          }
                          return _HistoryTile(
                            item: provider.items[index],
                            currencyFormatter: _currencyFormatter,
                            onTap: () => _openReceipt(provider.items[index]),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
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
      margin: const EdgeInsets.only(bottom: 10),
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
                        item.feeName.isNotEmpty ? item.feeName : item.reference,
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

class _LoadMoreButton extends StatelessWidget {
  final bool hasMore;
  final bool isLoading;
  final VoidCallback onPressed;

  const _LoadMoreButton({
    required this.hasMore,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasMore) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.eLearningBtnColor1,
            side: BorderSide(
              color: AppColors.eLearningBtnColor1.withValues(alpha: 0.28),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  'Load more',
                  style: AppTextStyles.normal700(
                    fontSize: 14,
                    color: AppColors.eLearningBtnColor1,
                  ),
                ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: AppColors.text10Light),
            const SizedBox(height: 14),
            Text(
              title,
              style: AppTextStyles.normal700(
                fontSize: 16,
                color: AppColors.backgroundDark,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: AppTextStyles.normal400(
                fontSize: 13,
                color: AppColors.text10Light,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
