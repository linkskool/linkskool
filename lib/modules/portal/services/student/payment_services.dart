import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:linkschool/modules/portal/model/student/payment_model.dart';
import 'package:linkschool/modules/services/api/api_service.dart';

class InvoiceService {
  final ApiService _apiService;

  InvoiceService(this._apiService);

  Future<InvoiceResponse> fetchInvoices(String studentId) async {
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

    final raw = response.rawData!;
    final responseBody = raw['response'];

    final Map<String, dynamic> data;
    if (responseBody is List && responseBody.isEmpty) {
      data = {'invoices': [], 'payments': []};
    } else if (responseBody is Map<String, dynamic>) {
      data = Map<String, dynamic>.from(responseBody);
      if (data.containsKey('invoice') && !data.containsKey('invoices')) {
        data['invoices'] = data.remove('invoice');
      }
    } else {
      throw Exception('Unexpected response format: ${responseBody.runtimeType}');
    }

    return InvoiceResponse.fromJson({
      'success': raw['success'] ?? true,
      'statusCode': response.statusCode,
      'response': data,
    });
  }
}
