class PaymentTransactionsPage {
  final PaymentTransactionStats stats;
  final PaymentTransactionBuckets buckets;
  final PaymentTransactionMeta meta;

  const PaymentTransactionsPage({
    required this.stats,
    required this.buckets,
    required this.meta,
  });

  factory PaymentTransactionsPage.fromJson(Map<String, dynamic> json) {
    return PaymentTransactionsPage(
      stats: PaymentTransactionStats.fromJson(json['stats']),
      buckets: PaymentTransactionBuckets.fromJson(json['data']),
      meta: PaymentTransactionMeta.fromJson(json['meta']),
    );
  }

  PaymentTransactionsPage append(PaymentTransactionsPage next) {
    return PaymentTransactionsPage(
      stats: next.stats,
      buckets: buckets.append(next.buckets),
      meta: next.meta,
    );
  }
}

class PaymentTransactionStats {
  final double totalIncome;
  final double totalExpenditure;

  const PaymentTransactionStats({
    required this.totalIncome,
    required this.totalExpenditure,
  });

  factory PaymentTransactionStats.fromJson(Map<String, dynamic> json) {
    return PaymentTransactionStats(
      totalIncome: _doubleValue(json['total_income']),
      totalExpenditure: _doubleValue(json['total_expenditure']),
    );
  }
}

class PaymentTransactionBuckets {
  final List<PaymentTransactionGroup> all;
  final List<PaymentTransactionGroup> receipt;
  final List<PaymentTransactionGroup> expenditure;

  const PaymentTransactionBuckets({
    required this.all,
    required this.receipt,
    required this.expenditure,
  });

  factory PaymentTransactionBuckets.fromJson(Map<String, dynamic> json) {
    return PaymentTransactionBuckets(
      all: _groups(json['all']),
      receipt: _groups(json['receipt']),
      expenditure: _groups(json['expenditure']),
    );
  }

  static List<PaymentTransactionGroup> _groups(dynamic value) {
    return (value as List)
        .map((item) => PaymentTransactionGroup.fromJson(item))
        .toList();
  }

  PaymentTransactionBuckets append(PaymentTransactionBuckets next) {
    return PaymentTransactionBuckets(
      all: PaymentTransactionGroup.mergeLists(all, next.all),
      receipt: PaymentTransactionGroup.mergeLists(receipt, next.receipt),
      expenditure:
          PaymentTransactionGroup.mergeLists(expenditure, next.expenditure),
    );
  }
}

class PaymentTransactionGroup {
  final String month;
  final String label;
  final double totalIncome;
  final double totalExpenditure;
  final int totalTransactions;
  final List<PaymentTransactionRecord> transactions;

  const PaymentTransactionGroup({
    required this.month,
    required this.label,
    required this.totalIncome,
    required this.totalExpenditure,
    required this.totalTransactions,
    required this.transactions,
  });

  factory PaymentTransactionGroup.fromJson(Map<String, dynamic> json) {
    return PaymentTransactionGroup(
      month: json['month'],
      label: json['label'],
      totalIncome: _doubleValue(json['total_income']),
      totalExpenditure: _doubleValue(json['total_expenditure']),
      totalTransactions: _intValue(json['total_transactions']),
      transactions: (json['transactions'] as List)
          .map((item) => PaymentTransactionRecord.fromJson(item))
          .toList(),
    );
  }

  PaymentTransactionGroup append(PaymentTransactionGroup next) {
    return PaymentTransactionGroup(
      month: month,
      label: label,
      totalIncome: totalIncome + next.totalIncome,
      totalExpenditure: totalExpenditure + next.totalExpenditure,
      totalTransactions: totalTransactions + next.totalTransactions,
      transactions: [...transactions, ...next.transactions],
    );
  }

  static List<PaymentTransactionGroup> mergeLists(
    List<PaymentTransactionGroup> current,
    List<PaymentTransactionGroup> next,
  ) {
    final groups = [...current];

    for (final nextGroup in next) {
      final index =
          groups.indexWhere((group) => group.month == nextGroup.month);
      if (index == -1) {
        groups.add(nextGroup);
      } else {
        groups[index] = groups[index].append(nextGroup);
      }
    }

    return groups;
  }
}

class PaymentTransactionRecord {
  final int id;
  final String type;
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
  final String accountNumber;
  final String accountName;
  final String levelName;

  const PaymentTransactionRecord({
    required this.id,
    required this.type,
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
    required this.accountNumber,
    required this.accountName,
    required this.levelName,
  });

  factory PaymentTransactionRecord.fromJson(Map<String, dynamic> json) {
    return PaymentTransactionRecord(
      id: _intValue(json['id']),
      type: json['type'],
      reference: json['reference'] ?? '',
      regNo: json['reg_no'],
      description: json['description'],
      name: json['name'],
      amount: _doubleValue(json['amount']),
      date: json['date'],
      year: json['year'],
      term: _intValue(json['term']),
      levelId: json['level_id'] == null ? 0 : _intValue(json['level_id']),
      classId: json['class_id'] == null ? 0 : _intValue(json['class_id']),
      status: _intValue(json['status']),
      accountNumber: json['account_number'],
      accountName: json['account_name'],
      levelName: json['level_name'] ?? '',
    );
  }

  bool get isReceipt => type == 'receipt';
}

class PaymentTransactionMeta {
  final int total;
  final int limit;
  final int currentPage;
  final int lastPage;
  final bool hasNext;
  final bool hasPrev;

  const PaymentTransactionMeta({
    required this.total,
    required this.limit,
    required this.currentPage,
    required this.lastPage,
    required this.hasNext,
    required this.hasPrev,
  });

  factory PaymentTransactionMeta.fromJson(Map<String, dynamic> json) {
    return PaymentTransactionMeta(
      total: _intValue(json['total']),
      limit: _intValue(json['limit']),
      currentPage: _intValue(json['current_page']),
      lastPage: _intValue(json['last_page']),
      hasNext: json['has_next'],
      hasPrev: json['has_prev'],
    );
  }
}

double _doubleValue(dynamic value) {
  if (value is num) return value.toDouble();
  return double.parse(value.toString());
}

int _intValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.parse(value.toString());
}
