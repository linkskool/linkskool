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

// ─── Payment History ─────────────────────────────────────────────────────────

class PaymentHistoryItem {
  final int id;
  final String reference;
  final double amount;
  final String feeName;
  final String paymentDate;
  final String status;
  final int term;
  final int year;

  const PaymentHistoryItem({
    required this.id,
    required this.reference,
    required this.amount,
    required this.feeName,
    required this.paymentDate,
    required this.status,
    required this.term,
    required this.year,
  });

  factory PaymentHistoryItem.fromJson(Map<String, dynamic> json) {
    return PaymentHistoryItem(
      id: _intValue(json['id']),
      reference: json['reference']?.toString() ?? '',
      amount: _doubleValue(json['amount']),
      feeName: json['fee_name']?.toString() ??
          json['description']?.toString() ??
          json['name']?.toString() ??
          '',
      paymentDate: json['payment_date']?.toString() ??
          json['created_at']?.toString() ??
          json['date']?.toString() ??
          '',
      status: json['status']?.toString() ?? '',
      term: _intValue(json['term']),
      year: _intValue(json['year']),
    );
  }

  String get termLabel {
    switch (term) {
      case 1:
        return 'First Term';
      case 2:
        return 'Second Term';
      case 3:
        return 'Third Term';
      default:
        return term > 0 ? 'Term $term' : '';
    }
  }

  bool get isSuccess =>
      status.toLowerCase() == 'success' || status.toLowerCase() == 'paid';
}

class PaymentHistoryPage {
  final List<PaymentHistoryItem> items;
  final int total;
  final int page;
  final int totalPages;

  const PaymentHistoryPage({
    required this.items,
    required this.total,
    required this.page,
    required this.totalPages,
  });

  factory PaymentHistoryPage.fromJson(Map<String, dynamic> json) {
    final raw = json['data'];
    List<dynamic> rawItems;
    Map<String, dynamic>? pagination;

    if (raw is List) {
      rawItems = raw;
    } else if (raw is Map) {
      rawItems = (raw['items'] ?? raw['data'] ?? []) as List<dynamic>;
      final pg = raw['pagination'] ?? raw['meta'] ?? raw;
      if (pg is Map) pagination = Map<String, dynamic>.from(pg);
    } else {
      rawItems = [];
    }

    final pg = pagination ?? (json['pagination'] ?? json['meta'] ?? {}) as Map;

    return PaymentHistoryPage(
      items: rawItems
          .whereType<Map>()
          .map((e) => PaymentHistoryItem.fromJson(e.cast<String, dynamic>()))
          .toList(),
      total: _intValue(pg['total'] ?? pg['total_count'] ?? rawItems.length),
      page: _intValue(pg['page'] ?? pg['current_page'] ?? 1),
      totalPages:
          _intValue(pg['total_pages'] ?? pg['last_page'] ?? 1),
    );
  }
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
