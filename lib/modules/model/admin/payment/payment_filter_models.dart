class PaymentLevel {
  final int id;
  final String levelName;

  PaymentLevel({
    required this.id,
    required this.levelName,
  });

  factory PaymentLevel.fromJson(Map<String, dynamic> json) {
    return PaymentLevel(
      id: _intValue(json['id']),
      levelName: json['level_name']?.toString() ?? '',
    );
  }
}

class PaymentClass {
  final int id;
  final String className;
  final int levelId;
  final String? formTeacher;

  PaymentClass({
    required this.id,
    required this.className,
    required this.levelId,
    this.formTeacher,
  });

  factory PaymentClass.fromJson(Map<String, dynamic> json) {
    return PaymentClass(
      id: _intValue(json['id']),
      className: json['class_name']?.toString() ?? '',
      levelId: _intValue(json['level_id']),
      formTeacher: json['form_teacher']?.toString(),
    );
  }
}

int _intValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
