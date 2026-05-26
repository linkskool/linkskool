import 'package:flutter/foundation.dart';
import 'package:linkschool/modules/portal/model/student/payment_model.dart';
import 'package:linkschool/modules/portal/services/student/payment_services.dart';

class InvoiceProvider with ChangeNotifier {
  final InvoiceService _invoiceService;

  List<StudentInvoice> _invoices = [];
  bool _isLoading = false;
  String? _error;

  List<StudentInvoice> get invoices => _invoices;
  bool get isLoading => _isLoading;
  String? get error => _error;

  InvoiceProvider(this._invoiceService);

  Future<void> fetchInvoiceData(String studentId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _invoices = await _invoiceService.fetchInvoices(studentId);
    } catch (e) {
      _error = e.toString();
      _invoices = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}

class PaymentHistoryProvider with ChangeNotifier {
  final PaymentHistoryService _service;

  static const _limit = 20;

  List<PaymentHistoryItem> _items = [];
  bool _isLoading = false;
  String? _error;
  bool _hasMore = true;
  int _page = 1;

  List<PaymentHistoryItem> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasMore => _hasMore;

  PaymentHistoryProvider(this._service);

  Future<void> fetchHistory({
    required String studentId,
    required int year,
    required int term,
  }) async {
    _isLoading = true;
    _error = null;
    _page = 1;
    _items = [];
    _hasMore = true;
    notifyListeners();

    try {
      final result = await _service.fetchHistory(
        studentId,
        year: year,
        term: term,
        page: 1,
        limit: _limit,
      );
      _items = result.items;
      _hasMore = result.items.length >= _limit;
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>?> fetchReceipt(int paymentId) {
    return _service.fetchReceipt(paymentId);
  }

  Future<void> loadMore({
    required String studentId,
    required int year,
    required int term,
  }) async {
    if (_isLoading || !_hasMore) return;
    _isLoading = true;
    notifyListeners();

    try {
      _page++;
      final result = await _service.fetchHistory(
        studentId,
        year: year,
        term: term,
        page: _page,
        limit: _limit,
      );
      _items.addAll(result.items);
      _hasMore = result.items.length >= _limit;
    } catch (e) {
      _page--;
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
