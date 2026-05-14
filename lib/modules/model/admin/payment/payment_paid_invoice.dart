class PaymentPaidInvoicesResult {
  final PaymentPaidInvoiceStats stats;
  final List<PaymentPaidInvoice> invoices;

  const PaymentPaidInvoicesResult({
    required this.stats,
    required this.invoices,
  });

  factory PaymentPaidInvoicesResult.empty() {
    return const PaymentPaidInvoicesResult(
      stats: PaymentPaidInvoiceStats(totalAmount: 0, count: 0),
      invoices: [],
    );
  }

  factory PaymentPaidInvoicesResult.fromJson(Map<String, dynamic> json) {
    final payload = (json['data'] as Map).cast<String, dynamic>();
    final invoicesData = payload['data'];

    return PaymentPaidInvoicesResult(
      stats: PaymentPaidInvoiceStats.fromJson(
        (payload['stats'] as Map).cast<String, dynamic>(),
      ),
      invoices: _paidInvoiceMaps(invoicesData)
          .map(PaymentPaidInvoice.fromJson)
          .toList(),
    );
  }
}

class PaymentPaidInvoiceStats {
  final double totalAmount;
  final int count;

  const PaymentPaidInvoiceStats({
    required this.totalAmount,
    required this.count,
  });

  factory PaymentPaidInvoiceStats.fromJson(Map<String, dynamic> json) {
    return PaymentPaidInvoiceStats(
      totalAmount: _doubleValue(json['total_amount']),
      count: _intValue(json['count']),
    );
  }
}

class PaymentPaidInvoice {
  final int id;
  final String reference;
  final String regNo;
  final String description;
  final String name;
  final double amount;
  final String date;
  final String year;
  final int term;
  final int levelId;
  final int classId;
  final int status;

  PaymentPaidInvoice({
    required this.id,
    required this.reference,
    required this.regNo,
    required this.description,
    required this.name,
    required this.amount,
    required this.date,
    required this.year,
    required this.term,
    required this.levelId,
    required this.classId,
    required this.status,
  });

  factory PaymentPaidInvoice.fromJson(Map<String, dynamic> json) {
    return PaymentPaidInvoice(
      id: _intValue(json['id']),
      reference: json['reference'].toString(),
      regNo: json['reg_no'].toString(),
      description: json['description'].toString(),
      name: json['name'].toString(),
      amount: _doubleValue(json['amount']),
      date: json['date'].toString(),
      year: json['year'].toString(),
      term: _intValue(json['term']),
      levelId: _intValue(json['level_id']),
      classId: _intValue(json['class_id']),
      status: _intValue(json['status']),
    );
  }

  String get termText {
    switch (term) {
      case 1:
        return 'First Term Fees Receipt';
      case 2:
        return 'Second Term Fees Receipt';
      default:
        return 'Third Term Fees Receipt';
    }
  }

  String get sessionText {
    final yearInt = int.parse(year);
    return '${yearInt - 1}/$year';
  }

  String get termFeesText {
    switch (term) {
      case 1:
        return 'First Term Fees';
      case 2:
        return 'Second Term Fees';
      default:
        return 'Third Term Fees';
    }
  }
}

Iterable<Map<String, dynamic>> _paidInvoiceMaps(dynamic value) sync* {
  if (value is List) {
    for (final item in value) {
      yield* _paidInvoiceMaps(item);
    }
    return;
  }

  if (value is Map) {
    final map = value.cast<String, dynamic>();
    if (_looksLikePaidInvoice(map)) {
      yield map;
      return;
    }

    for (final nestedValue in map.values) {
      yield* _paidInvoiceMaps(nestedValue);
    }
  }
}

bool _looksLikePaidInvoice(Map<String, dynamic> value) {
  return value.containsKey('reference') ||
      value.containsKey('reg_no') ||
      value.containsKey('amount') ||
      value.containsKey('invoice_details');
}

double _doubleValue(dynamic value) {
  if (value is num) return value.toDouble();
  final parsed = double.tryParse(value.toString());
  if (parsed != null) return parsed;
  throw FormatException('Expected numeric value, got "$value".');
}

int _intValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  final parsed = int.tryParse(value.toString());
  if (parsed != null) return parsed;
  throw FormatException('Expected integer value, got "$value".');
}
