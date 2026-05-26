import 'package:flutter/material.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/payment_receipt_screen.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/dashboard/empty_transactions_card.dart';
import 'package:linkschool/modules/portal/model/admin/payment/payment_receipt_data.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/dashboard/payment_dashboard_header.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/dashboard/payment_quick_action_card.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/dashboard/payment_section_header.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/dashboard/payment_stat_tile.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/dashboard/payment_transaction_item.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/dashboard/payment_wallet_card.dart';
import 'package:linkschool/modules/portal/admin/payment/widget/transaction_history_screen.dart';
import 'package:linkschool/modules/portal/model/admin/payment_dashboard_summary_model.dart';
import 'package:linkschool/modules/portal/providers/admin/payment/payment_provider.dart';
import 'package:provider/provider.dart';

import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';
import 'expenditure/expenditure_screen.dart';
import 'receipt/widgets/payment_level_class_selection_sheet.dart';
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
                      onTap: () => _openTransactionReceipt(tx),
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

  Future<void> _openTransactionReceipt(transaction) async {
    if (transaction.type != 'receipt') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Receipt not available for this item')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Color(0xFF16A34A)),
      ),
    );

    try {
      final provider = context.read<AdminPaymentProvider>();
      final raw = await provider.fetchReceipt(transaction.id);
      if (!mounted) return;
      Navigator.pop(context);

      if (raw == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receipt not available')),
        );
        return;
      }

      final receiptData = PaymentReceiptData.fromJson(raw);
      final levelName = provider.getLevelName(receiptData.receipt.levelId) ??
          transaction.levelName;
      final className =
          provider.getClassName(receiptData.receipt.classId) ?? '';

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentReceiptScreen(
            receiptData: receiptData,
            levelName: levelName,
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
    final paymentProvider = context.read<AdminPaymentProvider>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return PaymentLevelClassSelectionSheet(
          levels: levels,
          levelTitle: 'Select level',
          levelSubtitle: isForReceived
              ? 'Choose a level to view paid invoices.'
              : 'Choose a level to view outstanding invoices.',
          classesForLevel: paymentProvider.getClassesForLevel,
          onClassSelected: (level, classModel) {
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
