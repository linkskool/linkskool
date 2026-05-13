import 'payment_invoice_detail.dart';

class PaymentUnpaidStudent {
  final String studentId;
  final String regNo;
  final String name;
  final int levelId;
  final int classId;
  final List<PaymentUnpaidInvoice> invoices;

  PaymentUnpaidStudent({
    required this.studentId,
    required this.regNo,
    required this.name,
    required this.levelId,
    required this.classId,
    required this.invoices,
  });

  factory PaymentUnpaidStudent.fromJson(Map<String, dynamic> json) {
    return PaymentUnpaidStudent(
      studentId: json['student_id']?.toString() ?? '',
      regNo: json['reg_no']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      levelId: _intValue(json['level_id']),
      classId: _intValue(json['class_id']),
      invoices: (json['invoices'] as List?)
              ?.whereType<Map>()
              .map((item) => PaymentUnpaidInvoice.fromJson(
                    item.cast<String, dynamic>(),
                  ))
              .toList() ??
          [],
    );
  }

  double get totalAmount {
    return invoices.fold(0, (sum, invoice) => sum + invoice.totalAmount);
  }
}

class PaymentUnpaidInvoice {
  final int id;
  final String? reference;
  final List<PaymentInvoiceDetail> invoiceDetails;
  final double amountDue;
  final String year;
  final int term;

  PaymentUnpaidInvoice({
    required this.id,
    this.reference,
    required this.invoiceDetails,
    required this.amountDue,
    required this.year,
    required this.term,
  });

  factory PaymentUnpaidInvoice.fromJson(Map<String, dynamic> json) {
    return PaymentUnpaidInvoice(
      id: _intValue(json['id']),
      reference: json['reference']?.toString(),
      invoiceDetails: (json['invoice_details'] as List?)
              ?.whereType<Map>()
              .map((item) => PaymentInvoiceDetail.fromJson(
                    item.cast<String, dynamic>(),
                  ))
              .toList() ??
          [],
      amountDue: _doubleValue(json['amount_due']),
      year: json['year']?.toString() ?? '',
      term: _intValue(json['term']),
    );
  }

  double get totalAmount {
    return invoiceDetails.fold(0, (sum, detail) => sum + detail.amount);
  }

  String get termText {
    switch (term) {
      case 1:
        return 'First Term Fee Charges for';
      case 2:
        return 'Second Term Fee Charges for';
      default:
        return 'Third Term Fee Charges for';
    }
  }

  String get sessionText {
    final yearInt = int.tryParse(year) ?? 0;
    return '${yearInt - 1}/$year Session';
  }
}

double _doubleValue(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

int _intValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
