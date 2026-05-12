import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/admin/payment/transaction_receipt_screen.dart';
import 'package:linkschool/modules/admin/payment/widget/transaction_history_screen.dart';
import 'package:linkschool/modules/providers/admin/payment/payment_provider.dart';
import 'package:provider/provider.dart';

import '../../common/app_colors.dart';
import '../../common/text_styles.dart';
import '../../common/widgets/portal/profile/naira_icon.dart';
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
  static final NumberFormat _moneyFormat = NumberFormat('#,##0.00');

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
                        child: _buildWalletCard(dashboardData),
                      ),
                      const SizedBox(height: 14),
                      _buildAnimatedCard(
                        index: 1,
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildStatTile(
                                title: 'Received',
                                value: dashboardData?.income ?? 0,
                                color: const Color(0xFF16A34A),
                                icon: Icons.trending_up_rounded,
                                onTap: _showLevelSelectionForReceived,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatTile(
                                title: 'Outstanding',
                                value: dashboardData?.outstanding ?? 0,
                                color: const Color(0xFFDC2626),
                                icon: Icons.schedule_rounded,
                                onTap: _showLevelSelectionForOutstanding,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildAnimatedCard(
                        index: 2,
                        child: _buildSectionHeader('Quick actions'),
                      ),
                      const SizedBox(height: 12),
                      _buildAnimatedCard(
                        index: 3,
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildQuickActionCard(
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
                              child: _buildQuickActionCard(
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
                                child: _buildTransactionItem(tx),
                              ),
                            )
                      else
                        _buildAnimatedCard(
                          index: 5,
                          child: _buildEmptyTransactions(),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Revenue',
                  style: AppTextStyles.normal700(
                    fontSize: 24,
                    color: AppColors.backgroundDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Payment overview',
                  style: AppTextStyles.normal500(
                    fontSize: 13,
                    color: AppColors.text10Light,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        PaymentSettingScreen(onLogout: widget.onLogout),
                  ),
                );
              },
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE6EAF2)),
                ),
                child: const Icon(
                  Icons.settings_rounded,
                  size: 21,
                  color: AppColors.eLearningBtnColor1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletCard(PaymentDashboardSummary? dashboardData) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.eLearningBtnColor1,
            Color(0xFF1D4ED8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.eLearningBtnColor1.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Expected Revenue',
                  style: AppTextStyles.normal500(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ),
              _buildVisibilityPill(),
            ],
          ),
          const SizedBox(height: 18),
          _buildAmountText(
            value: dashboardData?.invoiced ?? 0,
            color: Colors.white,
            fontSize: 32,
            iconSize: 24,
          ),
          const SizedBox(height: 12),
          Text(
            'Total invoices raised for the active term',
            style: AppTextStyles.normal400(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisibilityPill() {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => setState(() => _hideAmounts = !_hideAmounts),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _hideAmounts
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
                size: 15,
                color: Colors.white,
              ),
              const SizedBox(width: 6),
              Text(
                _hideAmounts ? 'Show' : 'Hide',
                style: AppTextStyles.normal600(
                  fontSize: 12,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatTile({
    required String title,
    required double value,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 102),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EDF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 17, color: color),
                  ),
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded,
                      color: AppColors.text10Light.withValues(alpha: 0.6)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: AppTextStyles.normal500(
                  fontSize: 12,
                  color: AppColors.text10Light,
                ),
              ),
              const SizedBox(height: 5),
              _buildAmountText(
                value: value,
                color: AppColors.backgroundDark,
                fontSize: 18,
                iconSize: 13,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: AppTextStyles.normal700(
        fontSize: 18,
        color: AppColors.backgroundDark,
      ),
    );
  }

  Widget _buildQuickActionCard({
    required String title,
    required String subtitle,
    required String iconPath,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 116),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EDF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.eLearningBtnColor1.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: SvgPicture.asset(
                    iconPath,
                    width: 22,
                    height: 22,
                    colorFilter: const ColorFilter.mode(
                      AppColors.eLearningBtnColor1,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                style: AppTextStyles.normal700(
                  fontSize: 15,
                  color: AppColors.backgroundDark,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: AppTextStyles.normal400(
                  fontSize: 12,
                  color: AppColors.text10Light,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionHeader(PaymentDashboardSummary? dashboardData) {
    return Row(
      children: [
        Expanded(child: _buildSectionHeader('Recent transactions')),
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

  Widget _buildEmptyTransactions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 34,
            color: AppColors.text10Light.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 10),
          Text(
            'No transactions yet',
            style: AppTextStyles.normal600(
              fontSize: 15,
              color: AppColors.backgroundDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Recent payment activity will show here.',
            textAlign: TextAlign.center,
            style: AppTextStyles.normal400(
              fontSize: 12,
              color: AppColors.text10Light,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountText({
    required double value,
    required Color color,
    required double fontSize,
    required double iconSize,
  }) {
    if (_hideAmounts) {
      return Text(
        '****',
        style: AppTextStyles.normal700(
          fontSize: fontSize,
          color: color,
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NairaSvgIcon(color: color, width: iconSize, height: iconSize),
          const SizedBox(width: 4),
          Text(
            _moneyFormat.format(value),
            style: AppTextStyles.normal700(
              fontSize: fontSize,
              color: color,
            ),
          ),
        ],
      ),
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

  Widget _buildTransactionItem(Transaction transaction) {
    final isIncome = transaction.amount >= 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  TransactionReceiptScreen(transaction: transaction),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE8EDF5)),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.eLearningBtnColor1.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Center(
                    child: SvgPicture.asset(
                      'assets/icons/e_learning/receipt_list_icon.svg',
                      width: 21,
                      height: 21,
                      colorFilter: const ColorFilter.mode(
                        AppColors.eLearningBtnColor1,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.name.isEmpty
                            ? 'Unnamed transaction'
                            : transaction.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.normal700(
                          fontSize: 14,
                          color: AppColors.backgroundDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [
                          transaction.date,
                          transaction.levelName,
                        ].where((item) => item.isNotEmpty).join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.normal500(
                          fontSize: 12,
                          color: AppColors.text10Light,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isIncome ? '+' : '-',
                          style: AppTextStyles.normal700(
                            fontSize: 14,
                            color: isIncome
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFDC2626),
                          ),
                        ),
                        const SizedBox(width: 2),
                        NairaSvgIcon(
                          color: isIncome
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFDC2626),
                          width: 12,
                          height: 12,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          _moneyFormat.format(transaction.amount.abs()),
                          style: AppTextStyles.normal700(
                            fontSize: 14,
                            color: isIncome
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFDC2626),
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
}
