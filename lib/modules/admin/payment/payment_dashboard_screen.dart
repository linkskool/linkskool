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
import 'package:linkschool/modules/providers/admin/payment/payment_provider.dart';
import 'package:provider/provider.dart';

import '../../common/app_colors.dart';
import '../../common/text_styles.dart';
import '../../model/admin/payment_model.dart';
import 'expenditure/expenditure_screen.dart';
import 'receipt/payment_outstanding_screen.dart';
import 'receipt/payment_received_screen.dart';
import 'receipt/receipt_screen.dart' hide Level, ClassModel;
import 'settings/payment_setting_screen.dart';

class PaymentDashboardScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const PaymentDashboardScreen({super.key, required this.onLogout});

  @override
  State<PaymentDashboardScreen> createState() => _PaymentDashboardScreenState();
}

class _PaymentDashboardScreenState extends State<PaymentDashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;

  bool _hideAmounts = false;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadDashboardData();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  Future<void> _loadDashboardData({bool showLoader = true}) async {
    final provider = context.read<AdminPaymentProvider>();
    await provider.loadDashboard(showLoader: showLoader);

    if (!mounted) return;
    if (provider.dashboardData != null) _runEntranceAnimations();
  }

  void _runEntranceAnimations() {
    if (!mounted) return;
    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _slideController.forward();
    });
  }

  Widget _buildAnimatedCard({required Widget child, required int index}) {
    final double intervalStart = (index * 0.05).clamp(0.0, 0.8);
    final double intervalEnd = (intervalStart + 0.2).clamp(0.2, 1.0);

    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset(0, 0.3 + (index * 0.05).clamp(0.0, 0.5)),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: _slideController,
              curve: Interval(intervalStart, intervalEnd,
                  curve: Curves.elasticOut),
            )),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final paymentProvider = context.watch<AdminPaymentProvider>();
    final dashboardData = paymentProvider.dashboardData;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.eLearningBtnColor1,
          onRefresh: () => _loadDashboardData(showLoader: false),
          child: paymentProvider.isLoading
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _buildHeader(),
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.55,
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                  ],
                )
              : SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 18),
                      _buildAnimatedCard(
                        index: 0,
                        child: PaymentWalletCard(
                          dashboardData: dashboardData,
                          hideAmounts: _hideAmounts,
                          onToggleVisibility: _toggleAmountVisibility,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildAnimatedCard(
                        index: 1,
                        child: Row(
                          children: [
                            Expanded(
                              child: PaymentStatTile(
                                title: 'Received',
                                value: dashboardData?.income ?? 0,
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
                                value: dashboardData?.outstanding ?? 0,
                                color: const Color(0xFFDC2626),
                                icon: Icons.schedule_rounded,
                                hideAmount: _hideAmounts,
                                onTap: _showLevelSelectionForOutstanding,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildAnimatedCard(
                        index: 2,
                        child:
                            const PaymentSectionHeader(title: 'Quick actions'),
                      ),
                      const SizedBox(height: 12),
                      _buildAnimatedCard(
                        index: 3,
                        child: Row(
                          children: [
                            Expanded(
                              child: PaymentQuickActionCard(
                                title: 'Receipts',
                                subtitle: 'View collections',
                                iconPath:
                                    'assets/icons/e_learning/receipt_icon.svg',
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
                      ),
                      const SizedBox(height: 26),
                      _buildAnimatedCard(
                        index: 4,
                        child: _buildTransactionHeader(dashboardData),
                      ),
                      const SizedBox(height: 10),
                      if (dashboardData?.transactions.isNotEmpty == true)
                        ...dashboardData!.transactions.take(10).map(
                              (tx) => _buildAnimatedCard(
                                index: 5,
                                child: PaymentTransactionItem(
                                  transaction: tx,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          TransactionReceiptScreen(
                                        transaction: tx,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            )
                      else
                        _buildAnimatedCard(
                          index: 5,
                          child: const EmptyTransactionsCard(),
                        ),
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
        TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TransactionHistoryScreen(
                transactions: dashboardData?.transactions ?? [],
              ),
            ),
          ),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.eLearningBtnColor1,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            'See all',
            style: AppTextStyles.normal600(
              fontSize: 13,
              color: AppColors.eLearningBtnColor1,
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
      backgroundColor: AppColors.backgroundLight,
      builder: (BuildContext context) {
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4),
            child: Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Select Level',
                      style: AppTextStyles.normal600(
                          fontSize: 20,
                          color: const Color.fromRGBO(47, 85, 221, 1))),
                  const SizedBox(height: 24),
                  Flexible(
                    child: ListView.builder(
                      itemCount: levels.length,
                      itemBuilder: (context, index) {
                        final level = levels[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 8),
                          child: _buildLevelButton(level, isForReceived),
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

  Widget _buildLevelButton(Level level, bool isForReceived) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        _showClassSelectionForLevel(level, isForReceived);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(47, 85, 221, 1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(level.levelName,
            style: AppTextStyles.normal500(
                fontSize: 18, color: AppColors.backgroundLight),
            textAlign: TextAlign.center),
      ),
    );
  }

  void _showClassSelectionForLevel(Level level, bool isForReceived) {
    final classes =
        context.read<AdminPaymentProvider>().getClassesForLevel(level.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundLight,
      builder: (BuildContext context) {
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4),
            child: Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Select Class',
                      style: AppTextStyles.normal600(
                          fontSize: 20,
                          color: const Color.fromRGBO(47, 85, 221, 1))),
                  const SizedBox(height: 24),
                  Flexible(
                    child: ListView.builder(
                      itemCount: classes.length,
                      itemBuilder: (context, index) {
                        final classModel = classes[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 8),
                          child: _buildClassButton(
                              classModel, level, isForReceived),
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

  Widget _buildClassButton(
      ClassModel classModel, Level level, bool isForReceived) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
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
        } else {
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
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(47, 85, 221, 1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(classModel.className,
            style: AppTextStyles.normal500(
                fontSize: 18, color: AppColors.backgroundLight),
            textAlign: TextAlign.center),
      ),
    );
  }
}
