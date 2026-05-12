import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:linkschool/modules/model/admin/payment_dashboard_summary_model.dart';
import 'package:linkschool/modules/model/admin/payment_model.dart';
import 'package:linkschool/modules/model/admin/payment_transactions_model.dart';
import 'package:linkschool/modules/services/api/api_service.dart';

class PaymentService {
  final ApiService _apiService;

  PaymentService(this._apiService);

  Future<PaymentDashboardSummary?> getDashboardSummary({
    required String year,
    required int term,
  }) async {
    final response = await _apiService.get<PaymentDashboardSummary>(
      endpoint: 'portal/payments/dashboard/summary',
      queryParams: {'year': year, 'term': term},
      fromJson: (json) => PaymentDashboardSummary.fromJson(json['data']),
    );

    if (kDebugMode) {
      const encoder = JsonEncoder.withIndent('  ');
      final rawData = response.rawData;
      final dashboardData = rawData?['data'];

      debugPrint('Payment dashboard summary server response:');
      debugPrint(encoder.convert(rawData));
      debugPrint('Payment dashboard transactions from server:');
      debugPrint(encoder.convert(
        dashboardData is Map<String, dynamic>
            ? dashboardData['transactions']
            : null,
      ));
    }

    return response.data;
  }

  Future<PaymentTransactionsPage?> getTransactions({
    required String year,
    required int term,
    required int page,
    required int limit,
  }) async {
    final response = await _apiService.get<PaymentTransactionsPage>(
      endpoint: 'portal/payments/transactions',
      queryParams: {
        'year': year,
        'term': term,
        'page': page,
        'limit': limit,
      },
      fromJson: (json) => PaymentTransactionsPage.fromJson(json['data']),
    );

    if (kDebugMode) {
      const encoder = JsonEncoder.withIndent('  ');
      debugPrint('Payment transactions server response:');
      debugPrint(encoder.convert(response.rawData));
    }

    return response.data;
  }

  Future<List<PaidInvoice>> getPaidInvoices({
    required int levelId,
    required int classId,
    required String year,
    required int term,
  }) async {
    final response = await _apiService.get<List<PaidInvoice>>(
      endpoint: 'portal/payments/invoices/paid',
      queryParams: {
        'year': year,
        'term': term,
        'level_id': levelId,
        'class_id': classId,
      },
      fromJson: (json) => (json['data'] as List)
          .map((item) => PaidInvoice.fromJson(item))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<List<UnpaidStudent>> getUnpaidInvoices({
    required int levelId,
    required int classId,
    required String year,
    required int term,
  }) async {
    final response = await _apiService.get<List<UnpaidStudent>>(
      endpoint: 'portal/payments/invoices/unpaid',
      queryParams: {
        'year': year,
        'term': term,
        'level_id': levelId,
        'class_id': classId,
      },
      fromJson: (json) => (json['data'] as List)
          .map((item) => UnpaidStudent.fromJson(item))
          .toList(),
    );
    return response.data ?? [];
  }

  Future<bool> makePayment({
    required String invoiceId,
    required String reference,
    required String studentId,
    required String regNo,
    required String name,
    required List<InvoiceDetail> fees,
    required double amount,
    required int classId,
    required int levelId,
    required String year,
    required int term,
  }) async {
    final payload = {
      'invoice_id': invoiceId,
      'reference': reference,
      'reg_no': regNo,
      'name': name,
      'type': 'offline',
      'invoice_details': fees
          .map((fee) => {
                'fee_id': int.tryParse(fee.feeId) ?? 0,
                'fee_name': fee.feeName,
                'amount': fee.amount,
              })
          .toList(),
      'amount': amount,
      'class_id': classId,
      'level_id': levelId,
      'year': int.tryParse(year) ?? DateTime.now().year,
      'term': term,
    };

    final response = await _apiService.post(
      endpoint: 'portal/students/$studentId/make-payment',
      body: payload,
    );

    if (!response.success) {
      throw Exception('Payment failed: ${response.message}');
    }

    return true;
  }

  Future<IncomeReport> getIncomeReport(Map<String, dynamic> params) async {
    final response = await _apiService.post(
      endpoint: 'portal/payments/income/report/generate',
      body: params,
    );

    if (response.success && response.rawData != null) {
      return IncomeReport.fromJson(response.rawData!['data']);
    }

    throw Exception(response.message);
  }
}
