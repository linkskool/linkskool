import 'package:flutter/material.dart';
import 'package:linkschool/modules/admin/payment/transaction_receipt_screen.dart';
import 'package:linkschool/modules/admin/payment/widget/dashboard/empty_transactions_card.dart';
import 'package:linkschool/modules/admin/payment/widget/dashboard/payment_dashboard_header.dart';
import 'package:linkschool/modules/admin/payment/widget/dashboard/payment_quick_action_card.dart';
import 'package:linkschool/modules/admin/payment/widget/dashboard/payment_section_header.dart';
import 'package:linkschool/modules/admin/payment/widget/dashboard/payment_stat_tile.dart';
import 'package:linkschool/modules/admin/payment/widget/dashboard/payment_transaction_item.dart';
import 'package:linkschool/modules/admin/payment/widget/dashboard/payment_wallet_card.dart';
import 'package:linkschool/modules/admin/payment/widget/transaction_history_screen.dart';
import 'package:linkschool/modules/model/admin/payment_dashboard_summary_model.dart';
import 'package:linkschool/modules/providers/admin/payment/payment_provider.dart';
import 'package:provider/provider.dart';

import '../../common/app_colors.dart';
import '../../common/text_styles.dart';
import '../../model/admin/payment_model.dart';
import 'expenditure/expenditure_screen.dart';
import 'receipt/payment_outstanding_screen.dart';
import 'receipt/payment_received_screen.dart';
import 'receipt/receipt_screen.dart';
import 'settings/payment_setting_screen.dart';

class PaymentDashboardScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const PaymentDashboardScreen({super.key, required this.onLogout});

  @override
  State<PaymentDashboardScreen> createState() => _PaymentDashboardScreenState();
}

class _PaymentDashboardScreenState extends State<PaymentDashboardScreen> {
  bool _hideAmounts = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadDashboardData();
    });
  }

  Future<void> _loadDashboardData({bool showLoader = true}) async {
    final provider = context.read<AdminPaymentProvider>();
    await provider.loadDashboard(showLoader: showLoader);
  }

  @override
  Widget build(BuildContext context) {
    final paymentProvider = context.watch<AdminPaymentProvider>();
    final dashboardData = paymentProvider.dashboardData ??
        PaymentDashboardSummary(
          income: 0,
          invoiced: 0,
          outstanding: 0,
          transactions: const [],
        );

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.eLearningBtnColor1,
          onRefresh: () => _loadDashboardData(showLoader: false),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                if (paymentProvider.isLoading) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.eLearningBtnColor1,
                    backgroundColor: Color(0xFFE6EAF2),
                  ),
                ],
                const SizedBox(height: 18),
                PaymentWalletCard(
                  dashboardData: dashboardData,
                  hideAmounts: _hideAmounts,
                  onToggleVisibility: _toggleAmountVisibility,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: PaymentStatTile(
                        title: 'Received',
                        value: dashboardData.income,
                        color: const Color(0xFF16A34A),
                        icon: Icons.trending_up_rounded,
                        hideAmount: _hideAmounts,
                        onTap: _showLevelSelectionForReceived,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PaymentStatTile(
                        title: 'Outstanding',
                        value: dashboardData.outstanding,
                        color: const Color(0xFFDC2626),
                        icon: Icons.schedule_rounded,
                        hideAmount: _hideAmounts,
                        onTap: _showLevelSelectionForOutstanding,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const PaymentSectionHeader(title: 'Quick actions'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: PaymentQuickActionCard(
                        title: 'Receipts',
                        subtitle: 'View collections',
                        iconPath: 'assets/icons/e_learning/receipt_icon.svg',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ReceiptScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PaymentQuickActionCard(
                        title: 'Expenditure',
                        subtitle: 'Track expenses',
                        iconPath:
                            'assets/icons/e_learning/expenditure_icon.svg',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ExpenditureScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                _buildTransactionHeader(dashboardData),
                const SizedBox(height: 10),
                if (dashboardData.transactions.isNotEmpty)
                  ...dashboardData.transactions.map(
                    (tx) => PaymentTransactionItem(
                      transaction: tx,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TransactionReceiptScreen(
                            transaction: tx,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const EmptyTransactionsCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return PaymentDashboardHeader(
      onSettingsTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentSettingScreen(onLogout: widget.onLogout),
        ),
      ),
    );
  }

  void _toggleAmountVisibility() {
    setState(() => _hideAmounts = !_hideAmounts);
  }

  Widget _buildTransactionHeader(PaymentDashboardSummary? dashboardData) {
    return Row(
      children: [
        const Expanded(
          child: PaymentSectionHeader(title: 'Recent transactions'),
        ),
        Material(
          color: AppColors.eLearningBtnColor1.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const TransactionHistoryScreen(),
              ),
            ),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 9,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'See all',
                    style: AppTextStyles.normal700(
                      fontSize: 14,
                      color: AppColors.eLearningBtnColor1,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.eLearningBtnColor1,
                    size: 17,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showLevelSelectionForReceived() =>
      _showLevelSelection(isForReceived: true);

  void _showLevelSelectionForOutstanding() =>
      _showLevelSelection(isForReceived: false);

  void _showLevelSelection({required bool isForReceived}) {
    final levels = context.read<AdminPaymentProvider>().getAvailableLevels();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return _PaymentSelectionSheet<PaymentLevel>(
          title: 'Select level',
          subtitle: isForReceived
              ? 'Choose a level to view paid invoices.'
              : 'Choose a level to view outstanding invoices.',
          items: levels,
          emptyMessage: 'No levels available',
          itemTitle: (level) => level.levelName,
          itemSubtitle: (level) =>
              '${context.read<AdminPaymentProvider>().getClassesForLevel(level.id).length} classes',
          onSelected: (level) {
            Navigator.pop(context);
            _showClassSelectionForLevel(level, isForReceived);
          },
        );
      },
    );
  }

  void _showClassSelectionForLevel(PaymentLevel level, bool isForReceived) {
    final classes =
        context.read<AdminPaymentProvider>().getClassesForLevel(level.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return _PaymentSelectionSheet<PaymentClass>(
          title: 'Select class',
          subtitle: level.levelName,
          items: classes,
          emptyMessage: 'No classes available for this level',
          itemTitle: (classModel) => classModel.className,
          itemSubtitle: (classModel) =>
              classModel.formTeacher == null || classModel.formTeacher!.isEmpty
                  ? 'Class payments'
                  : 'Form teacher: ${classModel.formTeacher}',
          onSelected: (classModel) {
            Navigator.pop(context);
            _openClassPayments(classModel, level, isForReceived);
          },
        );
      },
    );
  }

  void _openClassPayments(
      PaymentClass classModel, PaymentLevel level, bool isForReceived) {
    if (isForReceived) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentReceivedScreen(
            levelId: level.id,
            classId: classModel.id,
            levelName: level.levelName,
            className: classModel.className,
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentOutstandingScreen(
          levelId: level.id,
          classId: classModel.id,
          levelName: level.levelName,
          className: classModel.className,
        ),
      ),
    );
  }
}

class _PaymentSelectionSheet<T> extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<T> items;
  final String emptyMessage;
  final String Function(T item) itemTitle;
  final String Function(T item) itemSubtitle;
  final ValueChanged<T> onSelected;

  const _PaymentSelectionSheet({
    required this.title,
    required this.subtitle,
    required this.items,
    required this.emptyMessage,
    required this.itemTitle,
    required this.itemSubtitle,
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
              title,
              style: AppTextStyles.normal700(
                fontSize: 20,
                color: AppColors.backgroundDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AppTextStyles.normal400(
                fontSize: 13,
                color: AppColors.text10Light,
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text(
                          emptyMessage,
                          style: AppTextStyles.normal500(
                            fontSize: 14,
                            color: AppColors.text10Light,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return InkWell(
                          onTap: () => onSelected(item),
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
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: AppColors.eLearningBtnColor1
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.school_outlined,
                                    color: AppColors.eLearningBtnColor1,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        itemTitle(item),
                                        style: AppTextStyles.normal600(
                                          fontSize: 15,
                                          color: AppColors.backgroundDark,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        itemSubtitle(item),
                                        style: AppTextStyles.normal400(
                                          fontSize: 12,
                                          color: AppColors.text10Light,
                                        ),
                                      ),
                                    ],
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
