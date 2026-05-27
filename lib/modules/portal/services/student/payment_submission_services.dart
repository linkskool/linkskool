import 'package:linkschool/modules/services/api/api_service.dart';

class PaymentSubmissionService {
  final ApiService _apiService;

  PaymentSubmissionService(this._apiService);

  /// Calls the server to initialize a Paystack transaction.
  /// Returns the checkout URL and reference to open in the WebView.
  Future<({String checkoutUrl, String reference})> initializeCheckout({
    required String studentId,
    required String invoiceId,
    required int amount,
    required String email,
    required List<Map<String, dynamic>> invoiceDetails,
    required int classId,
    required int levelId,
    required int year,
    required int term,
    required String regNo,
    required String name,
  }) async {
    final response = await _apiService.post<Map<String, dynamic>>(
      endpoint: 'portal/students/$studentId/payment/initiate',
      body: {
        'invoice_id': invoiceId,
        'reg_no': regNo,
        'name': name,
        'email': email,
        'type': 'online',
        'items': invoiceDetails,
        'class_id': classId,
        'level_id': levelId,
        'year': year,
        'term': term,
      },
    );

    if (!response.success) {
      throw Exception('Failed to initialize payment: ${response.message}');
    }

    final data = (response.rawData?['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final checkoutUrl = data['payment_url']?.toString();
    final reference = data['reference']?.toString();

    if (checkoutUrl == null || reference == null) {
      throw Exception('Server did not return a payment URL or reference.');
    }

    return (checkoutUrl: checkoutUrl, reference: reference);
  }

  Future<String?> checkPaymentStatus(String reference) async {
    final response = await _apiService.get<dynamic>(
      endpoint: 'portal/students/payment/status/$reference',
    );

    if (!response.success) return null;

    return (response.rawData?['data'] as Map?)?['status']?.toString();
  }
}
