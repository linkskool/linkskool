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
      id: json['id'],
      type: json['type'],
      reference: json['reference'] ?? '',
      regNo: json['reg_no'],
      description: json['description'],
      name: json['name'],
      amount: (json['amount'] as num).toDouble(),
      date: json['date'],
      year: json['year'],
      term: json['term'],
      levelId: json['level_id'] ?? 0,
      classId: json['class_id'] ?? 0,
      status: json['status'],
      levelName: json['level_name'] ?? '',
    );
  }
}
