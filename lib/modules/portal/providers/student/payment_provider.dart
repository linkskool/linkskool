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
