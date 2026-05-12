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
      invoiced: _doubleValue(
        summary['expected'],
      ),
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
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

class Transaction {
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
  final String levelName;

  Transaction({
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
    required this.levelName,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] ?? 0,
      type: json['type'] ?? '',
      reference: json['reference'] ?? '',
      regNo: json['reg_no'] ?? '',
      description: json['description'] ?? '',
      name: json['name'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      date: json['date'] ?? '',
      year: json['year'] ?? '',
      term: json['term'] ?? 0,
      levelId: json['level_id'] ?? 0,
      classId: json['class_id'] ?? 0,
      status: json['status'] ?? 0,
      levelName: json['level_name'] ?? '',
    );
  }
}

class PaidInvoice {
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

  PaidInvoice({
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

  factory PaidInvoice.fromJson(Map<String, dynamic> json) {
    return PaidInvoice(
      id: json['id'],
      reference: json['reference'] ?? '',
      regNo: json['reg_no'] ?? '',
      description: json['description'] ?? '',
      name: json['name'],
      amount: (json['amount'] ?? 0).toDouble(),
      date: json['date'],
      year: json['year'],
      term: json['term'],
      levelId: json['level_id'] ?? 0,
      classId: json['class_id'] ?? 0,
      status: json['status'],
    );
  }

  String get termText {
    switch (term) {
      case 1:
        return 'First Term Fees Receipt';
      case 2:
        return 'Second Term Fees Receipt';
      case 3:
        return 'Third Term Fees Receipt';
      default:
        return 'Term Fees Receipt';
    }
  }

  String get sessionText {
    int yearInt = int.tryParse(year) ?? 0;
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

class UnpaidStudent {
  final String studentId;
  final String regNo;
  final String name;
  final int levelId;
  final int classId;
  final List<UnpaidInvoice> invoices;

  UnpaidStudent({
    required this.studentId,
    required this.regNo,
    required this.name,
    required this.levelId,
    required this.classId,
    required this.invoices,
  });

  factory UnpaidStudent.fromJson(Map<String, dynamic> json) {
    return UnpaidStudent(
      studentId: json['student_id'].toString(),
      regNo: json['reg_no'].toString(),
      name: json['name'] ?? '',
      levelId: json['level_id'] ?? 0,
      classId: json['class_id'] ?? 0,
      invoices: (json['invoices'] as List?)
              ?.map((i) => UnpaidInvoice.fromJson(i))
              .toList() ??
          [],
    );
  }

  double get totalAmount {
    return invoices.fold(0.0, (sum, invoice) => sum + invoice.totalAmount);
  }
}

class UnpaidInvoice {
  final int id;
  final String? reference;
  final List<InvoiceDetail> invoiceDetails;
  final double amountDue;
  final String year;
  final int term;

  UnpaidInvoice({
    required this.id,
    this.reference,
    required this.invoiceDetails,
    required this.amountDue,
    required this.year,
    required this.term,
  });

  factory UnpaidInvoice.fromJson(Map<String, dynamic> json) {
    return UnpaidInvoice(
      id: json['id'] ?? 0,
      reference: json['reference']?.toString(),
      invoiceDetails: (json['invoice_details'] as List?)
              ?.map((d) => InvoiceDetail.fromJson(d))
              .toList() ??
          [],
      amountDue: (json['amount_due'] is num)
          ? (json['amount_due'] as num).toDouble()
          : double.tryParse(json['amount_due']?.toString() ?? '0') ?? 0.0,
      year: json['year'],
      term: json['term'],
    );
  }

  double get totalAmount {
    return invoiceDetails.fold(0.0, (sum, detail) => sum + detail.amount);
  }

  String get termText {
    switch (term) {
      case 1:
        return 'First Term Fee Charges for';
      case 2:
        return 'Second Term Fee Charges for';
      case 3:
        return 'Third Term Fee Charges for';
      default:
        return 'Term Fee Charges for';
    }
  }

  String get sessionText {
    int yearInt = int.tryParse(year) ?? 0;
    return '${yearInt - 1}/$year Session';
  }
}

class InvoiceDetail {
  final String feeId;
  final String feeName;
  final double amount;

  InvoiceDetail({
    required this.feeId,
    required this.feeName,
    required this.amount,
  });

  factory InvoiceDetail.fromJson(Map<String, dynamic> json) {
    // Handle 'amount' or 'fee_amount' and both string or number values
    final dynamic amountValue = json['amount'] ?? json['fee_amount'] ?? 0;
    return InvoiceDetail(
      feeId: json['fee_id'].toString(),
      feeName: json['fee_name'] ?? '',
      amount: (amountValue is num)
          ? (amountValue).toDouble()
          : double.tryParse(amountValue.toString()) ?? 0.0,
    );
  }
}

class Level {
  final int id;
  final String levelName;

  Level({required this.id, required this.levelName});

  factory Level.fromJson(Map<String, dynamic> json) {
    return Level(
      id: json['id'] ?? 0,
      levelName: json['level_name'] ?? '',
    );
  }
}

class ClassModel {
  final int id;
  final String className;
  final int levelId;
  final String? formTeacher;

  ClassModel({
    required this.id,
    required this.className,
    required this.levelId,
    this.formTeacher,
  });

  factory ClassModel.fromJson(Map<String, dynamic> json) {
    return ClassModel(
      id: json['id'] ?? 0,
      className: json['class_name'] ?? '',
      levelId: json['level_id'] ?? 0,
      formTeacher: json['form_teacher'],
    );
  }
}

// IncomeReport Models

class IncomeSummary {
  final double totalAmount;
  final int totalTransactions;
  final int uniqueStudents;

  IncomeSummary.fromJson(Map<String, dynamic> json)
      : totalAmount = (json['total_amount'] as num).toDouble(),
        totalTransactions = json['total_transactions'] as int,
        uniqueStudents = json['unique_students'] as int;
}

class ChartPoint {
  final String x;
  final double y;

  ChartPoint.fromJson(Map<String, dynamic> json)
      : x = json['x'] as String,
        y = (json['y'] as num).toDouble();
}

class IncomeTransaction {
  final String? id; // Changed to String? to handle '2025-09' format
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

  IncomeTransaction.fromJson(Map<String, dynamic> json)
      : id = json['id']?.toString(), // Handle both int and String id
        reference = json['reference'],
        regNo = json['reg_no'],
        description = json['description'],
        name = json['name'] as String,
        amount =
            json['amount'] != null ? (json['amount'] as num).toDouble() : null,
        date = json['date'],
        year = json['year'],
        term = json['term'],
        levelId = json['level_id'],
        classId = json['class_id'],
        status = json['status'],
        className = json['class_name'],
        levelName = json['level_name'],
        totalAmount = json['total_amount'] != null
            ? (json['total_amount'] as num).toDouble()
            : null,
        totalTransactions = json['total_transactions'],
        uniqueStudents = json['unique_students'];

  bool get isAggregated => totalAmount != null;
}

class IncomeReport {
  final IncomeSummary summary;
  final List<ChartPoint> chartData;
  final List<IncomeTransaction> transactions;

  IncomeReport.fromJson(Map<String, dynamic> json)
      : summary = IncomeSummary.fromJson(json['summary']),
        chartData = (json['chart_data'] as List)
            .map((e) => ChartPoint.fromJson(e.cast<String, dynamic>()))
            .toList(),
        transactions = (json['transactions'] as List)
            .map((e) => IncomeTransaction.fromJson(e.cast<String, dynamic>()))
            .toList();
}
