import 'package:flutter/foundation.dart';
import 'package:linkschool/modules/model/admin/payment_model.dart';
import 'package:linkschool/modules/providers/admin/payment/payment_provider.dart';

class InvoiceDetailsController extends ChangeNotifier {
  final AdminPaymentProvider _provider;
  final PaymentUnpaidStudent student;
  final PaymentUnpaidInvoice invoice;

  final Map<String, bool> _selectedFees = {};
  bool _selectAll = false;
  bool _isProcessingPayment = false;

  InvoiceDetailsController({
    required AdminPaymentProvider provider,
    required this.student,
    required this.invoice,
  }) : _provider = provider {
    _initializeSelections();
  }

  String get className {
    return _provider.getClassName(student.classId) ?? 'Unknown Class';
  }

  bool get selectAll => _selectAll;
  bool get isProcessingPayment => _isProcessingPayment;

  Set<String> get paidFeeIds {
    return invoice.itemsPaid.map((fee) => fee.feeId).toSet();
  }

  List<PaymentInvoiceDetail> get payableFees {
    final paidIds = paidFeeIds;
    return invoice.invoiceDetails
        .where((fee) => fee.amount > 0 && !paidIds.contains(fee.feeId))
        .toList();
  }

  List<PaymentInvoiceDetail> get selectedFeeItems {
    return payableFees.where(isFeeSelected).toList();
  }

  double get selectedTotal {
    return selectedFeeItems.fold(0, (sum, fee) => sum + fee.amount);
  }

  String generatePaymentReference() {
    return 'REF${DateTime.now().millisecondsSinceEpoch}';
  }

  bool isFeeSelected(PaymentInvoiceDetail fee) {
    return _selectedFees[fee.feeId] == true;
  }

  void toggleSelectAll(bool? value) {
    _selectAll = value ?? false;
    for (final fee in payableFees) {
      _selectedFees[fee.feeId] = _selectAll;
    }
    notifyListeners();
  }

  void toggleFee(String feeId, bool? value) {
    _selectedFees[feeId] = value ?? false;
    _selectAll = payableFees.every(isFeeSelected);
    notifyListeners();
  }

  Future<InvoicePaymentResult> processPayment({
    required String reference,
  }) async {
    final trimmedReference = reference.trim();
    final fees = selectedFeeItems;

    if (trimmedReference.isEmpty) {
      return const InvoicePaymentResult.failure(
        'Please enter a payment reference',
      );
    }

    if (fees.isEmpty) {
      return const InvoicePaymentResult.failure(
        'Please select at least one fee to proceed with payment',
      );
    }

    _isProcessingPayment = true;
    notifyListeners();

    try {
      final success = await _provider.makePayment(
        invoiceId: invoice.id.toString(),
        reference: trimmedReference,
        studentId: student.studentId,
        regNo: student.regNo,
        name: student.name,
        fees: fees,
        amount: selectedTotal,
        classId: student.classId,
        levelId: student.levelId,
      );

      if (!success) {
        return const InvoicePaymentResult.failure(
          'Payment processing failed. Please try again.',
        );
      }

      return const InvoicePaymentResult.success();
    } catch (error) {
      return InvoicePaymentResult.failure('An error occurred: $error');
    } finally {
      _isProcessingPayment = false;
      notifyListeners();
    }
  }

  void _initializeSelections() {
    for (final fee in payableFees) {
      _selectedFees[fee.feeId] = true;
    }
    _selectAll = payableFees.isNotEmpty;
  }
}

class InvoicePaymentResult {
  final bool isSuccess;
  final String? errorMessage;

  const InvoicePaymentResult._({
    required this.isSuccess,
    this.errorMessage,
  });

  const InvoicePaymentResult.success() : this._(isSuccess: true);

  const InvoicePaymentResult.failure(String errorMessage)
      : this._(
          isSuccess: false,
          errorMessage: errorMessage,
        );
}
