import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:linkschool/modules/portal/model/student/payment_model.dart';
import 'package:linkschool/modules/services/api/api_service.dart';

class InvoiceService {
  final ApiService _apiService;

  InvoiceService(this._apiService);


  Future<List<StudentInvoice>> fetchInvoices(String studentId) async {
    final db = Hive.box('userData').get('_db') as String;

    final response = await _apiService.get<Map<String, dynamic>>(
      endpoint: 'portal/students/$studentId/invoices',
      queryParams: {'_db': db},
    );

    if (kDebugMode) {
      debugPrint(
        '[InvoiceService] invoices response: '
        'studentId=$studentId, '
        'statusCode=${response.statusCode}, '
        'success=${response.success}, '
        'message=${response.message}, '
        'rawData=${response.rawData}',
      );
    }

    if (!response.success) {
      throw Exception('Failed to load invoices: ${response.message}');
    }

    final data = response.rawData?['data'];
    if (data is! List) return [];

    return data
        .whereType<Map>()
        .map((item) => StudentInvoice.fromJson(item.cast<String, dynamic>()))
        .toList();
  }
}

class PaymentHistoryService {
  final ApiService _apiService;

  PaymentHistoryService(this._apiService);

  Future<Map<String, dynamic>?> fetchReceipt(int paymentId) async {
    final db = Hive.box('userData').get('_db') as String;

    final response = await _apiService.get<Map<String, dynamic>>(
      endpoint: 'portal/payments/receipts/$paymentId',
      queryParams: {'_db': db},
    );

    if (kDebugMode) {
      debugPrint(
        '[PaymentHistoryService] receipt response: '
        'paymentId=$paymentId, '
        'statusCode=${response.statusCode}, '
        'success=${response.success}, '
        'message=${response.message}, '
        'rawData=${response.rawData}',
      );
    }

    if (!response.success) return null;
    return response.rawData;
  }

  Future<PaymentHistoryPage> fetchHistory(
    String studentId, {
    required int year,
    required int term,
    int page = 1,
    int limit = 20,
  }) async {
    final db = Hive.box('userData').get('_db') as String;

    final response = await _apiService.get<Map<String, dynamic>>(
      endpoint: 'portal/students/$studentId/payment/history',
      queryParams: {
        '_db': db,
        'year': year.toString(),
        'term': term.toString(),
        'page': page.toString(),
        'limit': limit.toString(),
      },
    );

    if (kDebugMode) {
      debugPrint(
        '[PaymentHistoryService] response: '
        'studentId=$studentId, year=$year, term=$term, page=$page, '
        'statusCode=${response.statusCode}, '
        'success=${response.success}, '
        'message=${response.message}, '
        'rawData=${response.rawData}',
      );
    }

    if (!response.success) {
      throw Exception('Failed to load payment history: ${response.message}');
    }

    return PaymentHistoryPage.fromJson(response.rawData ?? {});
  }
}
