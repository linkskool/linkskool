import 'payment_invoice_detail.dart';

class PaymentUnpaidInvoicesResult {
  final PaymentUnpaidInvoiceStats stats;
  final List<PaymentUnpaidStudent> students;

  const PaymentUnpaidInvoicesResult({
    required this.stats,
    required this.students,
  });

  factory PaymentUnpaidInvoicesResult.empty() {
    return const PaymentUnpaidInvoicesResult(
      stats: PaymentUnpaidInvoiceStats(
        totalAmount: 0,
        totalAmountPaid: 0,
        totalAmountDue: 0,
        invoiceCount: 0,
        studentCount: 0,
      ),
      students: [],
    );
  }

  factory PaymentUnpaidInvoicesResult.fromJson(Map<String, dynamic> json) {
    final payload = (json['data'] as Map?)?.cast<String, dynamic>() ?? json;

    return PaymentUnpaidInvoicesResult(
      stats: PaymentUnpaidInvoiceStats.fromJson(
        (payload['stats'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      students: _unpaidStudentMaps(payload['data'])
          .map(PaymentUnpaidStudent.fromJson)
          .toList(),
    );
  }
}

class PaymentUnpaidInvoiceStats {
  final double totalAmount;
  final double totalAmountPaid;
  final double totalAmountDue;
  final int invoiceCount;
  final int studentCount;

  const PaymentUnpaidInvoiceStats({
    required this.totalAmount,
    required this.totalAmountPaid,
    required this.totalAmountDue,
    required this.invoiceCount,
    required this.studentCount,
  });

  factory PaymentUnpaidInvoiceStats.fromJson(Map<String, dynamic> json) {
    return PaymentUnpaidInvoiceStats(
      totalAmount: _doubleValue(json['total_invoiced']),
      totalAmountPaid: _doubleValue(json['total_paid']),
      totalAmountDue: _doubleValue(json['total_outstanding']),
      invoiceCount: 0,
      studentCount: _intValue(json['student_count']),
    );
  }
}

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
    return amountDue;
  }

  double get amount => invoices.fold(0, (sum, invoice) => sum + invoice.amount);

  double get amountPaid {
    return invoices.fold(0, (sum, invoice) => sum + invoice.amountPaid);
  }

  double get amountDue {
    return invoices.fold(0, (sum, invoice) => sum + invoice.amountDue);
  }

  bool get hasPartialPayment {
    return amountPaid > 0 && amountPaid < amount;
  }
}

class PaymentUnpaidInvoice {
  final int id;
  final String? reference;
  final List<PaymentInvoiceDetail> invoiceDetails;
  final List<PaymentInvoiceDetail> itemsPaid;
  final double amount;
  final double amountPaid;
  final double amountDue;
  final String year;
  final int term;

  PaymentUnpaidInvoice({
    required this.id,
    this.reference,
    required this.invoiceDetails,
    required this.itemsPaid,
    required this.amount,
    required this.amountPaid,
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
      itemsPaid: (json['items_paid'] as List?)
              ?.whereType<Map>()
              .map((item) => PaymentInvoiceDetail.fromJson(
                    item.cast<String, dynamic>(),
                  ))
              .toList() ??
          [],
      amount: _doubleValue(json['amount']),
      amountPaid: _doubleValue(json['amount_paid']),
      amountDue: _doubleValue(json['amount_due']),
      year: json['year']?.toString() ?? '',
      term: _intValue(json['term']),
    );
  }

  double get totalAmount {
    return amountDue;
  }

  bool get hasPartialPayment {
    return amountPaid > 0 && amountPaid < amount;
  }

  bool get hasPaidItems => itemsPaid.isNotEmpty;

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

  String get termFeesText {
    switch (term) {
      case 1:
        return 'First Term Fees';
      case 2:
        return 'Second Term Fees';
      case 3:
        return 'Third Term Fees';
      default:
        return 'Term Fees';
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

Iterable<Map<String, dynamic>> _unpaidStudentMaps(dynamic value) sync* {
  if (value is List) {
    for (final item in value) {
      yield* _unpaidStudentMaps(item);
    }
    return;
  }

  if (value is Map) {
    final map = value.cast<String, dynamic>();
    if (_looksLikeUnpaidStudent(map)) {
      yield map;
      return;
    }

    for (final nestedValue in map.values) {
      yield* _unpaidStudentMaps(nestedValue);
    }
  }
}

bool _looksLikeUnpaidStudent(Map<String, dynamic> value) {
  return value.containsKey('student_id') ||
      value.containsKey('reg_no') && value.containsKey('invoices');
}
