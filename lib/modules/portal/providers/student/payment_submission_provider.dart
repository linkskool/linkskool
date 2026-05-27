import 'package:flutter/foundation.dart';
import 'package:linkschool/modules/portal/services/student/payment_submission_services.dart';

class PaymentProvider with ChangeNotifier {
  final PaymentSubmissionService _paymentService;

  PaymentProvider(this._paymentService);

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
  }) => _paymentService.initializeCheckout(
        studentId: studentId,
        invoiceId: invoiceId,
        amount: amount,
        email: email,
        invoiceDetails: invoiceDetails,
        classId: classId,
        levelId: levelId,
        year: year,
        term: term,
        regNo: regNo,
        name: name,
      );

  Future<String?> checkPaymentStatus(String reference) =>
      _paymentService.checkPaymentStatus(reference);
}
