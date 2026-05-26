import 'package:flutter/foundation.dart';
import 'package:linkschool/modules/portal/model/admin/payment/payment_receipt_data.dart';
import 'package:linkschool/modules/portal/model/admin/payment_model.dart';
import 'package:linkschool/modules/portal/providers/admin/payment/payment_provider.dart';

class PaymentReceivedController extends ChangeNotifier {
  final AdminPaymentProvider _provider;
  final int levelId;
  final String levelName;
  final String initialClassName;

  late int _currentClassId;
  String _selectedClass;
  String _searchQuery = '';
  bool _isLoading = true;
  List<PaymentPaidInvoice> _paidInvoices = [];
  PaymentPaidInvoiceStats _stats =
      const PaymentPaidInvoiceStats(totalAmount: 0, count: 0);

  PaymentReceivedController({
    required AdminPaymentProvider provider,
    required this.levelId,
    required int classId,
    required this.levelName,
    required this.initialClassName,
  })  : _provider = provider,
        _currentClassId = classId,
        _selectedClass = initialClassName;

  bool get isLoading => _isLoading;
  String get selectedClass => _selectedClass;
  String get searchQuery => _searchQuery;
  PaymentPaidInvoiceStats get stats => _stats;

  List<PaymentClass> get availableClasses {
    return _provider.getClassesForLevel(levelId);
  }

  Map<String, List<PaymentPaidInvoice>> get groupedInvoices {
    final filtered = _paidInvoices.where((invoice) {
      return invoice.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    final grouped = <String, List<PaymentPaidInvoice>>{};
    for (final invoice in filtered) {
      final key = '${invoice.name}_${invoice.regNo}';
      grouped.putIfAbsent(key, () => []).add(invoice);
    }
    return grouped;
  }

  Future<void> loadPaidInvoices() async {
    _isLoading = true;
    notifyListeners();

    try {
      final result =
          await _provider.fetchPaidInvoices(levelId, _currentClassId);
      _paidInvoices = result.invoices;
      _stats = result.stats;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectClass(PaymentClass classModel) async {
    _currentClassId = classModel.id;
    _selectedClass = classModel.className;
    await loadPaidInvoices();
  }

  void updateSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  String classNameFor(PaymentPaidInvoice invoice) {
    return _provider.getClassName(invoice.classId) ?? 'Unknown Class';
  }

  String levelNameFor(PaymentPaidInvoice invoice) {
    return _provider.getLevelName(invoice.levelId) ?? 'Unknown Level';
  }

  Future<PaymentReceiptData?> fetchReceipt(PaymentPaidInvoice invoice) async {
    final raw = await _provider.fetchReceipt(invoice.id);
    if (raw == null) return null;
    return PaymentReceiptData.fromJson(raw);
  }
}
