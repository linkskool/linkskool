import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/add_expenditure_screen.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/expenditure_report_models.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/expenditure_report_payment_screen.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/expense_history.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/widgets/expenditure_chart_card.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/widgets/expenditure_empty_state.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/widgets/expenditure_filter_sheet.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/widgets/expenditure_history_section.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/widgets/expenditure_metric_tile.dart';
import 'package:linkschool/modules/portal/admin/payment/expenditure/widgets/expenditure_summary_card.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/custom_toaster.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/portal/model/admin/account_model.dart';
import 'package:linkschool/modules/portal/model/admin/vendor/vendor_model.dart';
import 'package:linkschool/modules/portal/services/admin/payment/account_service.dart';
import 'package:linkschool/modules/portal/services/admin/payment/expenditure_service.dart';
import 'package:linkschool/modules/portal/services/admin/payment/vendor_service.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

class ExpenditureScreen extends StatefulWidget {
  const ExpenditureScreen({super.key});

  @override
  State<ExpenditureScreen> createState() => _ExpenditureScreenState();
}

class _ExpenditureScreenState extends State<ExpenditureScreen> {
  final ExpenditureService _expenditureService = locator<ExpenditureService>();
  final VendorService _vendorService = locator<VendorService>();
  final AccountService _accountService = locator<AccountService>();

  ExpenditureReport? _report;
  List<Vendor> _vendors = const [];
  List<AccountModel> _accounts = const [];
  bool _isLoading = true;
  bool _isAmountHidden = false;
  String? _errorMessage;

  Map<String, dynamic> _filterParams = {
    'report_type': 'monthly',
    'group_by': 'month',
  };

  @override
  void initState() {
    super.initState();
    _loadReferenceData();
    _loadData();
  }

  Future<void> _loadReferenceData() async {
    await Future.wait([
      _loadVendors(),
      _loadAccounts(),
    ]);
  }

  Future<void> _loadVendors() async {
    try {
      final response = await _vendorService.fetchVendors();
      if (!mounted) return;
      if (response.success && response.data != null) {
        setState(() => _vendors = response.data!);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _vendors = const []);
    }
  }

  Future<void> _loadAccounts() async {
    try {
      final response = await _accountService.fetchAccounts();
      if (!mounted) return;
      if (response.success && response.data != null) {
        setState(() => _accounts = response.data!.data);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _accounts = const []);
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final db = Hive.box('userData').get('_db');
      final payload = <String, dynamic>{
        ..._filterParams,
        '_db': db,
      };
      final response = await _expenditureService.generateReport(payload);

      if (!mounted) return;
      if (response.success && response.data != null) {
        setState(() {
          _report = ExpenditureReport.fromJson(response.data!);
          _isLoading = false;
        });
      } else {
        setState(() {
          _report = null;
          _isLoading = false;
          _errorMessage = response.message;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _report = null;
        _isLoading = false;
        _errorMessage = 'Unable to load expenses.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _report?.summary;
    final transactions =
        _report?.transactions ?? const <ExpenditureTransaction>[];
    final chartData = _report?.chartData ?? const [];
    final totalAmount = summary?.totalAmount ?? 0;
    final totalTransactions = summary?.totalTransactions ?? 0;
    final uniqueVendors = summary?.uniqueVendors ?? 0;
    final averageExpense =
        totalTransactions == 0 ? 0 : totalAmount / totalTransactions;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F9FC),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppColors.backgroundDark,
          ),
        ),
        title: Text(
          'Expenditures',
          style: AppTextStyles.normal700(
            fontSize: 20,
            color: AppColors.backgroundDark,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Filter expenses',
            onPressed: _showFilterSheet,
            icon: const Icon(
              Icons.tune_rounded,
              color: AppColors.eLearningBtnColor1,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.eLearningBtnColor1,
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isLoading)
                const LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.eLearningBtnColor1,
                  backgroundColor: Color(0xFFE6EAF2),
                ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                ExpenditureEmptyState(
                  icon: Icons.wifi_off_rounded,
                  title: _errorMessage!,
                  message:
                      'Pull down to retry. The dashboard is showing zero values for now.',
                ),
              ],
              const SizedBox(height: 16),
              ExpenditureSummaryCard(
                totalAmount: totalAmount,
                hideAmount: _isAmountHidden,
                onToggleAmount: () {
                  setState(() => _isAmountHidden = !_isAmountHidden);
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ExpenditureMetricTile(
                      title: 'Expenses',
                      value: totalTransactions.toString(),
                      icon: Icons.receipt_long_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ExpenditureMetricTile(
                      title: 'Vendors',
                      value: uniqueVendors.toString(),
                      icon: Icons.storefront_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ExpenditureMetricTile(
                      title: 'Avg spend',
                      value: averageExpense.toStringAsFixed(2),
                      icon: Icons.payments_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ExpenditureChartCard(
                chartData: chartData,
                reportType: _filterParams['report_type']?.toString() ?? '',
                groupBy: _filterParams['group_by']?.toString(),
              ),
              const SizedBox(height: 20),
              ExpenditureHistorySection(
                transactions: transactions,
                onSeeAll: _openFullReport,
                onTransactionTap: _openTransaction,
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddExpenditure,
        backgroundColor: AppColors.eLearningBtnColor1,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add expense'),
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ExpenditureFilterSheet(
          initialParams: _filterParams,
          vendors: _vendors
              .map(
                (vendor) => ExpenditureFilterOption(
                  label: vendor.vendorName,
                  value: vendor.id,
                ),
              )
              .toList(),
          accounts: _accounts
              .map(
                (account) => ExpenditureFilterOption(
                  label: account.accountName,
                  value: account.id,
                ),
              )
              .toList(),
          sessions: _availableSessions(),
          onApply: (params) {
            setState(() => _filterParams = params);
            _loadData();
          },
        );
      },
    );
  }

  void _openFullReport() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ExpenditureReportPaymentScreen(
          initialParams: _filterParams,
        ),
      ),
    );
  }

  Future<void> _openAddExpenditure() async {
    if (_vendors.isEmpty) {
      CustomToaster.toastError(context, 'Error', 'No vendors available');
      await _loadVendors();
      return;
    }

    final shouldRefresh = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddExpenditureScreen(vendor: _vendors.first),
      ),
    );

    if (shouldRefresh == true) {
      _loadData();
    }
  }

  void _openTransaction(ExpenditureTransaction transaction) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ExpenseHistoryScreen(
          grade: transaction.accountName ?? 'Unknown account',
          amount: transaction.amount,
          name: transaction.name,
          transaction: transaction.raw,
        ),
      ),
    );
  }

  List<int> _availableSessions() {
    final settings = Hive.box('userData').get('settings');
    final currentYear = int.tryParse(settings?['year']?.toString() ?? '') ??
        DateTime.now().year;
    return [for (int year = currentYear; year >= 2000; year--) year];
  }
}
