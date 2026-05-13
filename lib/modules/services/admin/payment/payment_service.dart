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

    return response.data;
  }

  Future<PaymentPaidInvoicesResult> getPaidInvoices({
    required int levelId,
    required int classId,
    required String year,
    required int term,
  }) async {
    final response = await _apiService.get<dynamic>(
      endpoint: 'portal/payments/invoices/paid',
      queryParams: {
        'year': year,
        'term': term,
        'level_id': levelId,
        'class_id': classId,
      },
    );

    final rawData = response.rawData;
    if (rawData == null) return PaymentPaidInvoicesResult.empty();

    return PaymentPaidInvoicesResult.fromJson(rawData);
  }

  Future<PaymentUnpaidInvoicesResult> getUnpaidInvoicesResult({
    required int levelId,
    required int classId,
    required String year,
    required int term,
  }) async {
    final response = await _apiService.get<dynamic>(
      endpoint: 'portal/payments/invoices/unpaid',
      queryParams: {
        'year': year,
        'term': term,
        'level_id': levelId,
        'class_id': classId,
      },
    );

    if (kDebugMode) {
      const encoder = JsonEncoder.withIndent('  ');
      debugPrint('Outstanding invoices server response:');
      debugPrint(encoder.convert(response.rawData));
    }

    final rawData = response.rawData;
    if (rawData == null) return PaymentUnpaidInvoicesResult.empty();

    return PaymentUnpaidInvoicesResult.fromJson(rawData);
  }

  Future<List<PaymentUnpaidStudent>> getUnpaidInvoices({
    required int levelId,
    required int classId,
    required String year,
    required int term,
  }) async {
    final result = await getUnpaidInvoicesResult(
      levelId: levelId,
      classId: classId,
      year: year,
      term: term,
    );
    return result.students;
  }

  Future<Map<String, dynamic>?> getReceipt(int id) async {
    final response = await _apiService.get<dynamic>(
      endpoint: 'portal/payments/receipts/$id',
    );

    if (kDebugMode) {
      const encoder = JsonEncoder.withIndent('  ');
      debugPrint('Payment receipt server response:');
      debugPrint(encoder.convert(response.rawData));
    }

    return response.rawData;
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

  Future<PaymentIncomeReport> getIncomeReport(
    Map<String, dynamic> params,
  ) async {
    final response = await _apiService.post(
      endpoint: 'portal/payments/income/report/generate',
      body: params,
    );

    if (response.success && response.rawData != null) {
      return PaymentIncomeReport.fromJson(
        (response.rawData!['data'] as Map).cast<String, dynamic>(),
      );
    }

    throw Exception(response.message);
  }
}
