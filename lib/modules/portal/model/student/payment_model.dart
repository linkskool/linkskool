class InvoiceDetail {
  final int feeId;
  final String feeName;
  final double amount;

  const InvoiceDetail({
    required this.feeId,
    required this.feeName,
    required this.amount,
  });

  factory InvoiceDetail.fromJson(Map<String, dynamic> json) {
    return InvoiceDetail(
      feeId: _intValue(json['fee_id']),
      feeName: json['fee_name']?.toString() ?? '',
      amount: _doubleValue(json['amount']),
    );
  }

  Map<String, dynamic> toRequestMap() => {
        'fee_id': feeId,
        'fee_name': feeName,
        'amount': amount.toString(),
      };
}

class StudentInvoice {
  final int id;
  final List<InvoiceDetail> invoiceDetails;
  final List<InvoiceDetail> itemsPaid;
  final List<InvoiceDetail> outstandingItems;
  final double amount;
  final double amountPaid;
  final double amountDue;
  final double outstandingTotal;
  final int year;
  final int term;
  final int status;

  const StudentInvoice({
    required this.id,
    required this.invoiceDetails,
    required this.itemsPaid,
    required this.outstandingItems,
    required this.amount,
    required this.amountPaid,
    required this.amountDue,
    required this.outstandingTotal,
    required this.year,
    required this.term,
    required this.status,
  });

  factory StudentInvoice.fromJson(Map<String, dynamic> json) {
    return StudentInvoice(
      id: _intValue(json['id']),
      invoiceDetails: _parseDetails(json['invoice_details']),
      itemsPaid: _parseDetails(json['items_paid']),
      outstandingItems: _parseDetails(json['outstanding_items']),
      amount: _doubleValue(json['amount']),
      amountPaid: _doubleValue(json['amount_paid']),
      amountDue: _doubleValue(json['amount_due']),
      outstandingTotal: _doubleValue(json['outstanding_total']),
      year: _intValue(json['year']),
      term: _intValue(json['term']),
      status: _intValue(json['status']),
    );
  }

  bool get hasPartialPayment => amountPaid > 0 && amountPaid < amount;
  bool get hasPaidItems => itemsPaid.isNotEmpty;
  bool get isPaid => status == 1 || amountDue <= 0;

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

  String get sessionText => '${year - 1}/$year Session';
}

List<InvoiceDetail> _parseDetails(dynamic value) {
  if (value is! List) return [];
  return value.whereType<Map>().map((item) {
    return InvoiceDetail.fromJson(item.cast<String, dynamic>());
  }).toList();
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
