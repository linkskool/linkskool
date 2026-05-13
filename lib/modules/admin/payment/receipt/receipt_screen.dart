import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:linkschool/modules/admin/payment/receipt/generate_report/report_payment.dart';
import 'package:linkschool/modules/admin/payment/receipt/student_list_screen.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/receipt_chart_card.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/receipt_empty_state.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/receipt_filter_sheet.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/receipt_history_section.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/receipt_metric_tile.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/receipt_selection_sheet.dart';
import 'package:linkschool/modules/admin/payment/receipt/widgets/receipt_summary_card.dart';
import 'package:linkschool/modules/common/app_colors.dart';
import 'package:linkschool/modules/common/text_styles.dart';
import 'package:linkschool/modules/model/admin/payment_model.dart';
import 'package:linkschool/modules/providers/admin/payment/payment_provider.dart';
import 'package:linkschool/modules/services/admin/payment/payment_service.dart';
import 'package:linkschool/modules/services/api/api_service.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  late final PaymentService _paymentService;
  final AdminPaymentProvider _paymentProvider = locator<AdminPaymentProvider>();

  PaymentIncomeReport? _report;
  bool _isLoading = true;
  bool _isAmountHidden = false;
  String? _errorMessage;

  Map<String, dynamic> _filterParams = {
    'report_type': 'monthly',
    'group_by': 'level',
  };

  @override
  void initState() {
    super.initState();
    _paymentService = PaymentService(locator<ApiService>());
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final params = Map<String, dynamic>.from(_filterParams);
      params['_db'] = Hive.box('userData').get('_db');
      final report = await _paymentService.getIncomeReport(params);

      if (!mounted) return;
      setState(() {
        _report = report;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _report = null;
        _isLoading = false;
        _errorMessage = 'Unable to load received payments.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = _report?.summary;
    final transactions =
        _report?.transactions ?? const <PaymentIncomeTransaction>[];
    final chartData = _report?.chartData ?? const <PaymentChartPoint>[];
    final totalAmount = summary?.totalAmount ?? 0;
    final totalTransactions = summary?.totalTransactions ?? 0;
    final uniqueStudents = summary?.uniqueStudents ?? 0;
    final averagePayment =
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
          'Received Payments',
          style: AppTextStyles.normal700(
            fontSize: 20,
            color: AppColors.backgroundDark,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Filter payments',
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
                ReceiptEmptyState(
                  icon: Icons.wifi_off_rounded,
                  title: _errorMessage!,
                  message:
                      'Pull down to retry. The dashboard is showing zero values for now.',
                ),
              ],
              const SizedBox(height: 16),
              ReceiptSummaryCard(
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
                    child: ReceiptMetricTile(
                      title: 'Transactions',
                      value: totalTransactions.toString(),
                      icon: Icons.receipt_long_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ReceiptMetricTile(
                      title: 'Students',
                      value: uniqueStudents.toString(),
                      icon: Icons.school_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ReceiptMetricTile(
                      title: 'Avg payment',
                      value: averagePayment.toStringAsFixed(2),
                      icon: Icons.payments_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ReceiptChartCard(
                chartData: chartData,
                reportType: _filterParams['report_type']?.toString() ?? '',
                groupBy: _filterParams['group_by']?.toString(),
              ),
              const SizedBox(height: 20),
              ReceiptHistorySection(
                transactions: transactions,
                onSeeAll: _openFullReport,
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showLevelSelectionSheet,
        backgroundColor: AppColors.eLearningBtnColor1,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add receipt'),
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ReceiptFilterSheet(
          initialParams: _filterParams,
          levels: _paymentProvider.getAvailableLevels(),
          classes: _allAvailableClasses(),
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
        builder: (context) => ReportPaymentScreen(
          initialParams: _filterParams,
        ),
      ),
    );
  }

  void _showLevelSelectionSheet() {
    final levels = _paymentProvider.getAvailableLevels();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundLight,
      builder: (context) {
        return ReceiptSelectionSheet<PaymentLevel>(
          title: 'Select level',
          items: levels,
          labelBuilder: (level) => level.levelName,
          onSelected: (level) {
            Navigator.pop(context);
            _showClassSelectionSheet(level);
          },
        );
      },
    );
  }

  void _showClassSelectionSheet(PaymentLevel level) {
    final classes = _paymentProvider.getClassesForLevel(level.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundLight,
      builder: (context) {
        return ReceiptSelectionSheet<PaymentClass>(
          title: 'Select class',
          items: classes,
          labelBuilder: (classModel) => classModel.className,
          onSelected: (classModel) {
            Navigator.pop(context);
            _openStudentList(classModel);
          },
        );
      },
    );
  }

  void _openStudentList(PaymentClass classModel) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StudentListScreen(
          levelId: classModel.levelId,
          classId: classModel.id,
          className: classModel.className,
        ),
      ),
    );
  }

  List<PaymentClass> _allAvailableClasses() {
    return _paymentProvider
        .getAvailableLevels()
        .expand((level) => _paymentProvider.getClassesForLevel(level.id))
        .toList();
  }

  List<int> _availableSessions() {
    final settings = Hive.box('userData').get('settings');
    final currentYear = int.tryParse(settings?['year']?.toString() ?? '') ??
        DateTime.now().year;
    return [for (int year = currentYear; year >= 2000; year--) year];
  }
}
