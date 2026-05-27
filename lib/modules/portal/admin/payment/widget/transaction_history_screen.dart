import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:linkschool/modules/portal/admin/payment/receipt/payment_receipt_screen.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/common/widgets/portal/profile/naira_icon.dart';
import 'package:linkschool/modules/portal/model/admin/payment/payment_receipt_data.dart';
import 'package:linkschool/modules/portal/model/admin/payment_transactions_model.dart';
import 'package:linkschool/modules/portal/providers/admin/payment/payment_provider.dart';
import 'package:provider/provider.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  static const int _initialPage = 1;
  static const int _pageLimit = 25;

  final _currencyFormatter = NumberFormat('#,##0.00');

  PaymentTransactionsPage? _transactionsPage;
  String _selectedFilter = 'All';
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadTransactionsFromServer();
    });
  }

  Future<void> _loadTransactionsFromServer() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final page = await _fetchTransactionsPage(_initialPage);

      if (!mounted) return;
      setState(() => _transactionsPage = page);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadMoreTransactions() async {
    final current = _transactionsPage;
    if (current == null || !current.meta.hasNext || _isLoadingMore) return;

    setState(() => _isLoadingMore = true);

    try {
      final next = await _fetchTransactionsPage(current.meta.currentPage + 1);
      if (!mounted || next == null) return;
      setState(() => _transactionsPage = current.append(next));
    } finally {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  Future<PaymentTransactionsPage?> _fetchTransactionsPage(int page) {
    return context.read<AdminPaymentProvider>().fetchTransactions(
          page: page,
          limit: _pageLimit,
        );
  }

  Future<void> _openTransactionReceipt(PaymentTransactionRecord tx) async {
    if (!tx.isReceipt) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: Color(0xFF2F55DD)),
      ),
    );

    try {
      final provider = context.read<AdminPaymentProvider>();
      final raw = await provider.fetchReceipt(tx.id);
      if (!mounted) return;
      Navigator.pop(context);

      if (raw == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Receipt not available')),
        );
        return;
      }

      final receiptData = PaymentReceiptData.fromJson(raw);
      final levelName =
          provider.getLevelName(receiptData.receipt.levelId) ?? tx.levelName;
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

  List<String> get _filterOptions => const [
        'All',
        'Income',
        'Expenditure',
      ];

  List<PaymentTransactionGroup> get _visibleGroups {
    final page = _transactionsPage;
    if (page == null) return const [];

    return switch (_selectedFilter) {
      'Income' => page.buckets.receipt,
      'Expenditure' => page.buckets.expenditure,
      _ => page.buckets.all,
    };
  }

  int get _visibleTransactionCount {
    return _visibleGroups.fold<int>(
      0,
      (count, group) => count + group.transactions.length,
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
        centerTitle: false,
        titleSpacing: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.backgroundDark,
          ),
        ),
        title: Text(
          'Transaction History',
          style: AppTextStyles.normal700(
            fontSize: 22,
            color: AppColors.backgroundDark,
          ),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.eLearningBtnColor1,
          onRefresh: _loadTransactionsFromServer,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildHeader()),
              if (_isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyTransactionsState(
                    icon: Icons.error_outline_rounded,
                    title: 'Unable to load transactions',
                    message: _error!,
                  ),
                )
              else if (_visibleGroups.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyTransactionsState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions found',
                    message: 'Transactions for this period will appear here.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  sliver: SliverList.builder(
                    itemCount: _visibleGroups.length + 1,
                    itemBuilder: (context, index) {
                      if (index == _visibleGroups.length) {
                        return _LoadMoreTransactionsButton(
                          hasNext: _transactionsPage?.meta.hasNext == true,
                          isLoading: _isLoadingMore,
                          onPressed: _loadMoreTransactions,
                        );
                      }

                      return _TransactionMonthSection(
                        group: _visibleGroups[index],
                        currencyFormatter: _currencyFormatter,
                        onTapTransaction: _openTransactionReceipt,
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final stats = _transactionsPage?.stats;
    final meta = _transactionsPage?.meta;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  title: 'Income',
                  amount: stats?.totalIncome ?? 0,
                  color: const Color(0xFF16A34A),
                  icon: Icons.south_west_rounded,
                  currencyFormatter: _currencyFormatter,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryCard(
                  title: 'Expenditure',
                  amount: stats?.totalExpenditure ?? 0,
                  color: const Color(0xFFDC2626),
                  icon: Icons.north_east_rounded,
                  currencyFormatter: _currencyFormatter,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  meta == null
                      ? 'Loading transactions'
                      : 'Showing $_visibleTransactionCount of ${meta.total}',
                  style: AppTextStyles.normal600(
                    fontSize: 15,
                    color: AppColors.backgroundDark,
                  ),
                ),
              ),
              Text(
                meta == null ? '' : 'Page ${meta.currentPage}/${meta.lastPage}',
                style: AppTextStyles.normal500(
                  fontSize: 12,
                  color: AppColors.text10Light,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filterOptions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final option = _filterOptions[index];
                final isSelected = _selectedFilter == option;

                return ChoiceChip(
                  label: Text(option),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedFilter = option),
                  selectedColor: AppColors.eLearningBtnColor1,
                  backgroundColor:
                      AppColors.eLearningBtnColor1.withValues(alpha: 0.08),
                  showCheckmark: false,
                  labelStyle: AppTextStyles.normal600(
                    fontSize: 13,
                    color: isSelected
                        ? Colors.white
                        : AppColors.eLearningBtnColor1,
                  ),
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.eLearningBtnColor1
                        : AppColors.eLearningBtnColor1.withValues(alpha: 0.14),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadMoreTransactionsButton extends StatelessWidget {
  final bool hasNext;
  final bool isLoading;
  final VoidCallback onPressed;

  const _LoadMoreTransactionsButton({
    required this.hasNext,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasNext) return const SizedBox.shrink();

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

class _SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final Color color;
  final IconData icon;
  final NumberFormat currencyFormatter;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
    required this.currencyFormatter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 17),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.normal600(
                    fontSize: 12,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              NairaSvgIcon(color: color),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  currencyFormatter.format(amount),
                  style: AppTextStyles.normal700(
                    fontSize: 15,
                    color: AppColors.backgroundDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TransactionMonthSection extends StatelessWidget {
  final PaymentTransactionGroup group;
  final NumberFormat currencyFormatter;
  final ValueChanged<PaymentTransactionRecord> onTapTransaction;

  const _TransactionMonthSection({
    required this.group,
    required this.currencyFormatter,
    required this.onTapTransaction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  group.label,
                  style: AppTextStyles.normal700(
                    fontSize: 16,
                    color: AppColors.backgroundDark,
                  ),
                ),
              ),
              Text(
                '${group.totalTransactions} transactions',
                style: AppTextStyles.normal500(
                  fontSize: 12,
                  color: AppColors.text10Light,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...group.transactions.map(
            (transaction) => _TransactionTile(
              transaction: transaction,
              currencyFormatter: currencyFormatter,
              onTap: transaction.isReceipt
                  ? () => onTapTransaction(transaction)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final PaymentTransactionRecord transaction;
  final NumberFormat currencyFormatter;
  final VoidCallback? onTap;

  const _TransactionTile({
    required this.transaction,
    required this.currencyFormatter,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = transaction.isReceipt
        ? const Color(0xFF16A34A)
        : const Color(0xFFDC2626);
    final icon = transaction.isReceipt
        ? Icons.south_west_rounded
        : Icons.north_east_rounded;
    final sign = transaction.isReceipt ? '+' : '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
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
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.name,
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
                          _MetaPill(
                            icon: Icons.calendar_month_rounded,
                            label: _formatDate(transaction.date),
                          ),
                          _MetaPill(
                            icon: Icons.school_rounded,
                            label: transaction.levelName,
                          ),
                          _MetaPill(
                            icon: Icons.badge_outlined,
                            label: transaction.regNo,
                          ),
                        ],
                      ),
                      if (transaction.accountName.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          transaction.accountName,
                          style: AppTextStyles.normal500(
                            fontSize: 12,
                            color: AppColors.text10Light,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      transaction.isReceipt ? 'Income' : 'Expenditure',
                      style: AppTextStyles.normal600(
                        fontSize: 11,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          sign,
                          style: AppTextStyles.normal700(
                            fontSize: 14,
                            color: color,
                          ),
                        ),
                        const SizedBox(width: 2),
                        NairaSvgIcon(color: color),
                        const SizedBox(width: 2),
                        Text(
                          currencyFormatter.format(transaction.amount),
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
    return DateFormat('MMM d, yyyy').format(DateTime.parse(value));
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaPill({
    required this.icon,
    required this.label,
  });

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

class _EmptyTransactionsState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _EmptyTransactionsState({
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
