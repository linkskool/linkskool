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
      id: json['id'] ?? 0,
      reference: json['reference']?.toString() ?? '',
      regNo: json['reg_no']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      amount: _doubleValue(json['amount']),
      date: json['date']?.toString() ?? '',
      year: json['year']?.toString() ?? '',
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
    final yearInt = int.tryParse(year) ?? 0;
    return '${yearInt - 1}/$year';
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
