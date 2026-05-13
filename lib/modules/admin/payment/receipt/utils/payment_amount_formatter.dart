String formatPaymentAmount(double amount) {
  final isNegative = amount < 0;
  final value = amount.abs().toStringAsFixed(2);
  final parts = value.split('.');
  final whole = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  return '${isNegative ? '-' : ''}₦$whole.${parts.last}';
}
