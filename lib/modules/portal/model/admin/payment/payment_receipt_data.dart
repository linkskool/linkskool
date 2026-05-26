class PaymentReceiptData {
  final ReceiptInfo receipt;
  final InvoiceInfo invoice;
  final PaidSummary paidSummary;
  final OutstandingSummary outstandingSummary;
  final List<PaymentHistoryEntry> paymentHistory;

  const PaymentReceiptData({
    required this.receipt,
    required this.invoice,
    required this.paidSummary,
    required this.outstandingSummary,
    required this.paymentHistory,
  });

  factory PaymentReceiptData.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? json;
    return PaymentReceiptData(
      receipt: ReceiptInfo.fromJson(
        (data['receipt'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      invoice: InvoiceInfo.fromJson(
        (data['invoice'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      paidSummary: PaidSummary.fromJson(
        (data['paid_summary'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      outstandingSummary: OutstandingSummary.fromJson(
        (data['outstanding_summary'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      paymentHistory: ((data['payment_history'] as List?) ?? [])
          .map(
            (e) => PaymentHistoryEntry.fromJson(
              (e as Map).cast<String, dynamic>(),
            ),
          )
          .toList(),
    );
  }
}

class ReceiptInfo {
  final int id;
  final String reference;
  final String regNo;
  final String name;
  final double amount;
  final String memo;
  final String date;
  final String year;
  final int term;
  final int levelId;
  final int classId;
  final int status;
  final List<FeeItem> itemsPaid;

  const ReceiptInfo({
    required this.id,
    required this.reference,
    required this.regNo,
    required this.name,
    required this.amount,
    required this.memo,
    required this.date,
    required this.year,
    required this.term,
    required this.levelId,
    required this.classId,
    required this.status,
    required this.itemsPaid,
  });

  bool get isPaid => status == 1;

  String get termName {
    switch (term) {
      case 1:
        return 'First Term';
      case 2:
        return 'Second Term';
      default:
        return 'Third Term';
    }
  }

  String get sessionText {
    final yearInt = int.tryParse(year) ?? 0;
    return '${yearInt - 1}/$year';
  }

  String get formattedDate {
    try {
      final dt = DateTime.parse(date);
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return date;
    }
  }

  factory ReceiptInfo.fromJson(Map<String, dynamic> json) {
    return ReceiptInfo(
      id: _intVal(json['id']),
      reference: json['reference']?.toString() ?? '',
      regNo: json['reg_no']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      amount: _doubleVal(json['amount']),
      memo: json['memo']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      year: json['year']?.toString() ?? '',
      term: _intVal(json['term']),
      levelId: _intVal(json['level_id']),
      classId: _intVal(json['class_id']),
      status: _intVal(json['status']),
      itemsPaid: ((json['items_paid'] as List?) ?? [])
          .map((e) => FeeItem.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
    );
  }
}

class InvoiceInfo {
  final int id;
  final List<FeeItem> invoiceDetails;
  final double amount;
  final double amountPaid;
  final double amountDue;
  final String year;
  final int term;
  final int status;

  const InvoiceInfo({
    required this.id,
    required this.invoiceDetails,
    required this.amount,
    required this.amountPaid,
    required this.amountDue,
    required this.year,
    required this.term,
    required this.status,
  });

  factory InvoiceInfo.fromJson(Map<String, dynamic> json) {
    return InvoiceInfo(
      id: _intVal(json['id']),
      invoiceDetails: ((json['invoice_details'] as List?) ?? [])
          .map((e) => FeeItem.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      amount: _doubleVal(json['amount']),
      amountPaid: _doubleVal(json['amount_paid']),
      amountDue: _doubleVal(json['amount_due']),
      year: json['year']?.toString() ?? '',
      term: _intVal(json['term']),
      status: _intVal(json['status']),
    );
  }
}

class PaidSummary {
  final List<FeeItem> items;
  final double total;

  const PaidSummary({required this.items, required this.total});

  factory PaidSummary.fromJson(Map<String, dynamic> json) {
    return PaidSummary(
      items: ((json['items'] as List?) ?? [])
          .map((e) => FeeItem.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      total: _doubleVal(json['total']),
    );
  }
}

class OutstandingSummary {
  final List<FeeItem> items;
  final double total;

  const OutstandingSummary({required this.items, required this.total});

  bool get hasOutstanding => total > 0;

  factory OutstandingSummary.fromJson(Map<String, dynamic> json) {
    return OutstandingSummary(
      items: ((json['items'] as List?) ?? [])
          .map((e) => FeeItem.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      total: _doubleVal(json['total']),
    );
  }
}

class FeeItem {
  final String feeId;
  final String feeName;
  final double amount;

  const FeeItem({
    required this.feeId,
    required this.feeName,
    required this.amount,
  });

  factory FeeItem.fromJson(Map<String, dynamic> json) {
    return FeeItem(
      feeId: json['fee_id']?.toString() ?? '',
      feeName: json['fee_name']?.toString() ?? '',
      amount: _doubleVal(json['amount']),
    );
  }
}

class PaymentHistoryEntry {
  final int id;
  final String reference;
  final double amount;
  final List<FeeItem> itemsPaid;
  final String date;
  final int status;

  const PaymentHistoryEntry({
    required this.id,
    required this.reference,
    required this.amount,
    required this.itemsPaid,
    required this.date,
    required this.status,
  });

  factory PaymentHistoryEntry.fromJson(Map<String, dynamic> json) {
    return PaymentHistoryEntry(
      id: _intVal(json['id']),
      reference: json['reference']?.toString() ?? '',
      amount: _doubleVal(json['amount']),
      itemsPaid: ((json['items_paid'] as List?) ?? [])
          .map((e) => FeeItem.fromJson((e as Map).cast<String, dynamic>()))
          .toList(),
      date: json['date']?.toString() ?? '',
      status: _intVal(json['status']),
    );
  }
}

double _doubleVal(dynamic v) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? 0;
}

int _intVal(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse(v?.toString() ?? '') ?? 0;
}
