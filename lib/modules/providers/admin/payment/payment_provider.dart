import 'package:flutter/foundation.dart';
import 'package:linkschool/modules/auth/model/user.dart' as auth;
import 'package:linkschool/modules/auth/provider/auth_provider.dart';
import 'package:linkschool/modules/model/admin/payment_dashboard_summary_model.dart';
import 'package:linkschool/modules/model/admin/payment_model.dart';
import 'package:linkschool/modules/model/admin/payment_transactions_model.dart';
import 'package:linkschool/modules/services/admin/payment/payment_service.dart';

class AdminPaymentProvider with ChangeNotifier {
  final PaymentService _service;
  final AuthProvider _authProvider;

  PaymentDashboardSummary? _dashboardData;
  bool _isLoading = false;
  String? _error;

  AdminPaymentProvider(this._service, this._authProvider);

  PaymentDashboardSummary? get dashboardData => _dashboardData;
  bool get isLoading => _isLoading;
  String? get error => _error;

  String get _year => _authProvider.user?.settings.year ?? '';
  int get _term => _authProvider.user?.settings.term ?? 0;

  Future<void> loadDashboard({bool showLoader = true}) async {
    if (showLoader) {
      _isLoading = true;
    }
    _error = null;
    notifyListeners();

    try {
      _dashboardData = await _service.getDashboardSummary(
        year: _year,
        term: _term,
      );
    } catch (e) {
      _error = e.toString();
    } finally {
      if (showLoader) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<PaymentPaidInvoicesResult> fetchPaidInvoices(
      int levelId, int classId) {
    return _service.getPaidInvoices(
      levelId: levelId,
      classId: classId,
      year: _year,
      term: _term,
    );
  }

  Future<List<PaymentUnpaidStudent>> fetchUnpaidInvoices(
      int levelId, int classId) {
    return _service.getUnpaidInvoices(
      levelId: levelId,
      classId: classId,
      year: _year,
      term: _term,
    );
  }

  Future<PaymentUnpaidInvoicesResult> fetchUnpaidInvoicesResult(
      int levelId, int classId) {
    return _service.getUnpaidInvoicesResult(
      levelId: levelId,
      classId: classId,
      year: _year,
      term: _term,
    );
  }

  Future<Map<String, dynamic>?> fetchReceipt(int id) {
    return _service.getReceipt(id);
  }

  Future<PaymentTransactionsPage?> fetchTransactions({
    required int page,
    required int limit,
  }) {
    return _service.getTransactions(
      year: _year,
      term: _term,
      page: page,
      limit: limit,
    );
  }

  Future<bool> makePayment({
    required String invoiceId,
    required String reference,
    required String studentId,
    required String regNo,
    required String name,
    required List<PaymentInvoiceDetail> fees,
    required double amount,
    required int classId,
    required int levelId,
  }) {
    return _service.makePayment(
      invoiceId: invoiceId,
      reference: reference,
      studentId: studentId,
      regNo: regNo,
      name: name,
      fees: fees,
      amount: amount,
      classId: classId,
      levelId: levelId,
      year: _year,
      term: _term,
    );
  }

  List<PaymentLevel> getAvailableLevels() {
    final authLevels = _authProvider.user?.levels ?? [];
    final authClasses = _authProvider.user?.classes ?? [];
    return authLevels
        .where((l) => authClasses
            .any((cls) => cls.levelId == l.id && cls.className.isNotEmpty))
        .map((l) => PaymentLevel(id: l.id, levelName: l.levelName))
        .toList();
  }

  List<PaymentClass> getClassesForLevel(int levelId) {
    final authClasses = _authProvider.user?.classes ?? [];
    return authClasses
        .where((cls) => cls.levelId == levelId && cls.className.isNotEmpty)
        .map((cls) => PaymentClass(
              id: cls.id,
              className: cls.className,
              levelId: cls.levelId,
              formTeacher: cls.formTeacher,
            ))
        .toList();
  }

  String? getLevelName(int levelId) {
    final levels = _authProvider.user?.levels ?? [];
    for (final l in levels) {
      if (l.id == levelId && l.levelName.isNotEmpty) return l.levelName;
    }
    return null;
  }

  String? getClassName(int classId) {
    final classes = _authProvider.user?.classes ?? <auth.Class>[];
    for (final c in classes) {
      if (c.id == classId && c.className.isNotEmpty) return c.className;
    }
    return null;
  }
}
