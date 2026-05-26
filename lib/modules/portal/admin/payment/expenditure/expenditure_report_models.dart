import 'package:linkschool/modules/portal/model/admin/payment_model.dart';

class ExpenditureReport {
  final ExpenditureSummary summary;
  final List<PaymentChartPoint> chartData;
  final List<ExpenditureTransaction> transactions;

  const ExpenditureReport({
    required this.summary,
    required this.chartData,
    required this.transactions,
  });

  factory ExpenditureReport.fromJson(Map<String, dynamic> json) {
    return ExpenditureReport(
      summary: ExpenditureSummary.fromJson(
        (json['summary'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      chartData: (json['chart_data'] as List? ?? [])
          .whereType<Map>()
          .map(
            (item) => PaymentChartPoint.fromJson({
              'x': item['x']?.toString() ?? '',
              'y': _doubleValue(item['y']),
            }),
          )
          .toList(),
      transactions: (json['transactions'] as List? ?? [])
          .whereType<Map>()
          .map(
            (item) =>
                ExpenditureTransaction.fromJson(item.cast<String, dynamic>()),
          )
          .toList(),
    );
  }
}

class ExpenditureSummary {
  final double totalAmount;
  final int totalTransactions;
  final int uniqueVendors;

  const ExpenditureSummary({
    required this.totalAmount,
    required this.totalTransactions,
    required this.uniqueVendors,
  });

  factory ExpenditureSummary.fromJson(Map<String, dynamic> json) {
    return ExpenditureSummary(
      totalAmount: _doubleValue(json['total_amount']),
      totalTransactions: _intValue(json['total_transactions']),
      uniqueVendors: _intValue(
        json['unique_vendors'] ?? json['total_vendors'] ?? json['vendors'],
      ),
    );
  }
}

class ExpenditureTransaction {
  final String? id;
  final String name;
  final double amount;
  final String? date;
  final String? accountName;
  final String? description;
  final double? totalAmount;
  final int? totalTransactions;
  final int? uniqueVendors;
  final Map<String, dynamic> raw;

  const ExpenditureTransaction({
    required this.id,
    required this.name,
    required this.amount,
    required this.date,
    required this.accountName,
    required this.description,
    required this.totalAmount,
    required this.totalTransactions,
    required this.uniqueVendors,
    required this.raw,
  });

  factory ExpenditureTransaction.fromJson(Map<String, dynamic> json) {
    final totalAmount = json['total_amount'];
    return ExpenditureTransaction(
      id: json['id']?.toString(),
      name: (json['name'] ??
              json['vendor_name'] ??
              json['customer_name'] ??
              json['account_name'] ??
              'Unknown')
          .toString(),
      amount: _doubleValue(json['amount']),
      date: json['date']?.toString(),
      accountName: json['account_name']?.toString(),
      description: json['description']?.toString(),
      totalAmount: totalAmount == null ? null : _doubleValue(totalAmount),
      totalTransactions: json['total_transactions'] == null
          ? null
          : _intValue(json['total_transactions']),
      uniqueVendors: json['unique_vendors'] == null
          ? null
          : _intValue(json['unique_vendors']),
      raw: json,
    );
  }

  bool get isAggregated => totalAmount != null;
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
