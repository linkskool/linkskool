class PaymentIncomeSummary {
  final double totalAmount;
  final int totalTransactions;
  final int uniqueStudents;

  PaymentIncomeSummary.fromJson(Map<String, dynamic> json)
      : totalAmount = _doubleValue(json['total_amount']),
        totalTransactions = _intValue(json['total_transactions']),
        uniqueStudents = _intValue(json['unique_students']);
}

class PaymentChartPoint {
  final String x;
  final double y;

  PaymentChartPoint.fromJson(Map<String, dynamic> json)
      : x = json['x']?.toString() ?? '',
        y = _doubleValue(json['y']);
}

class PaymentIncomeTransaction {
  final String? id;
  final String? reference;
  final String? regNo;
  final String? description;
  final String name;
  final double? amount;
  final String? date;
  final String? year;
  final int? term;
  final int? levelId;
  final int? classId;
  final int? status;
  final String? className;
  final String? levelName;
  final double? totalAmount;
  final int? totalTransactions;
  final int? uniqueStudents;

  PaymentIncomeTransaction.fromJson(Map<String, dynamic> json)
      : id = json['id']?.toString(),
        reference = json['reference']?.toString(),
        regNo = json['reg_no']?.toString(),
        description = json['description']?.toString(),
        name = json['name']?.toString() ?? '',
        amount = json['amount'] == null ? null : _doubleValue(json['amount']),
        date = json['date']?.toString(),
        year = json['year']?.toString(),
        term = json['term'] == null ? null : _intValue(json['term']),
        levelId = json['level_id'] == null ? null : _intValue(json['level_id']),
        classId = json['class_id'] == null ? null : _intValue(json['class_id']),
        status = json['status'] == null ? null : _intValue(json['status']),
        className = json['class_name']?.toString(),
        levelName = json['level_name']?.toString(),
        totalAmount = json['total_amount'] == null
            ? null
            : _doubleValue(json['total_amount']),
        totalTransactions = json['total_transactions'] == null
            ? null
            : _intValue(json['total_transactions']),
        uniqueStudents = json['unique_students'] == null
            ? null
            : _intValue(json['unique_students']);

  bool get isAggregated => totalAmount != null;
}

class PaymentIncomeReport {
  final PaymentIncomeSummary summary;
  final List<PaymentChartPoint> chartData;
  final List<PaymentIncomeTransaction> transactions;

  PaymentIncomeReport.fromJson(Map<String, dynamic> json)
      : summary = PaymentIncomeSummary.fromJson(
          (json['summary'] as Map?)?.cast<String, dynamic>() ?? {},
        ),
        chartData = (json['chart_data'] as List? ?? [])
            .whereType<Map>()
            .map((item) => PaymentChartPoint.fromJson(
                  item.cast<String, dynamic>(),
                ))
            .toList(),
        transactions = (json['transactions'] as List? ?? [])
            .whereType<Map>()
            .map((item) => PaymentIncomeTransaction.fromJson(
                  item.cast<String, dynamic>(),
                ))
            .toList();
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
