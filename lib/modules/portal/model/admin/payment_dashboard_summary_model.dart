import 'package:linkschool/modules/portal/model/admin/payment_dashboard_transaction_model.dart';

class PaymentDashboardSummary {
  final double income;
  final double invoiced;
  final double outstanding;
  final List<Transaction> transactions;

  PaymentDashboardSummary({
    required this.income,
    required this.invoiced,
    required this.outstanding,
    required this.transactions,
  });

  factory PaymentDashboardSummary.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : json;

    return PaymentDashboardSummary(
      income: _doubleValue(summary['income']),
      invoiced: _doubleValue(summary['expected']),
      outstanding: _doubleValue(summary['outstanding']),
      transactions: (json['transactions'] as List?)
              ?.map((t) => Transaction.fromJson(t))
              .toList() ??
          [],
    );
  }
}

double _doubleValue(dynamic value) {
  if (value is num) return value.toDouble();
  return double.parse(value.toString());
}
