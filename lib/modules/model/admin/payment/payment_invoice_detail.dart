class PaymentInvoiceDetail {
  final String feeId;
  final String feeName;
  final double amount;

  PaymentInvoiceDetail({
    required this.feeId,
    required this.feeName,
    required this.amount,
  });

  factory PaymentInvoiceDetail.fromJson(Map<String, dynamic> json) {
    final amountValue = json['amount'] ?? json['fee_amount'] ?? 0;

    return PaymentInvoiceDetail(
      feeId: json['fee_id']?.toString() ?? '',
      feeName: json['fee_name']?.toString() ?? '',
      amount: amountValue is num
          ? amountValue.toDouble()
          : double.tryParse(amountValue.toString()) ?? 0,
    );
  }
}
