class CourseModel {
  final int id;
  final int? programId;
  final String courseName;
  final String description;
  final String imageUrl;
  final String slug;
  final int discount;
  final String? learningType;
  final String? cohortStartDate;
  final int? cohortId;
  final bool isFree;
  final String? trialType;
  final int trialValue;
  final double cost;
  final bool isEnrolled;
  final int? lessonsTaken;
  final String? nextAction;

  CourseModel({
    required this.slug,
    this.discount = 0,
    this.learningType,
    this.cohortStartDate,
    required this.id,
    this.programId,
    required this.courseName,
    required this.description,
    required this.imageUrl,
    required this.cohortId,
    required this.isFree,
    required this.trialType,
    required this.trialValue,
    required this.cost,
    required this.isEnrolled,
    this.lessonsTaken,
    this.nextAction,
  });

  factory CourseModel.fromJson(Map<String, dynamic> json,
      {int? programIdOverride}) {
    final int idVal = json['course_id'] ?? json['id'] ?? 0;
    final slug = json['slug']?.toString().trim();
    if (slug == null || slug.isEmpty) {
      throw const FormatException('Course slug is required');
    }

    double parseCost(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      if (val is String) return double.tryParse(val) ?? 0.0;
      return 0.0;
    }

    return CourseModel(
      programId: programIdOverride ?? json['program_id'] as int?,
      id: idVal,
      courseName: json['course_name'] ?? "",
      description: json['description'] ?? "",
      imageUrl: json['image_url'] ?? "",
      cohortId: json['cohort_id'],
      isFree: (json['is_free'] == true) || (json['is_free'] == 1),
      trialType: json['trial_type']?.toString(),
      trialValue: json['trial_value'] is int
          ? json['trial_value']
          : (json['trial_value'] != null
              ? int.tryParse(json['trial_value'].toString()) ?? 0
              : 0),
      cost: parseCost(json['cost']),
      isEnrolled: json['is_enrolled'] ?? false,
      lessonsTaken: json['lessons_taken'] is int
          ? json['lessons_taken']
          : (json['lessons_taken'] != null
              ? int.tryParse(json['lessons_taken'].toString())
              : null),
      slug: slug,
      discount: json['discount'] is int
          ? json['discount']
          : int.tryParse(json['discount']?.toString() ?? '0') ?? 0,
      learningType: json['learning_type']?.toString(),
      cohortStartDate: json['cohort_start_date']?.toString(),
      nextAction: json['nextAction']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'course_id': id,
      'program_id': programId,
      'course_name': courseName,
      'description': description,
      'image_url': imageUrl,
      'cohort_id': cohortId,
      'is_free': isFree,
      'trial_type': trialType,
      'trial_value': trialValue,
      'cost': cost,
      'is_enrolled': isEnrolled,
      'lessons_taken': lessonsTaken,
      'slug': slug,
      'discount': discount,
      'learning_type': learningType,
      'cohort_start_date': cohortStartDate,
      'nextAction': nextAction,
    };
  }

  CourseModel copyWith({String? nextAction}) {
    return CourseModel(
      id: id,
      programId: programId,
      courseName: courseName,
      description: description,
      imageUrl: imageUrl,
      slug: slug,
      discount: discount,
      learningType: learningType,
      cohortStartDate: cohortStartDate,
      cohortId: cohortId,
      isFree: isFree,
      trialType: trialType,
      trialValue: trialValue,
      cost: cost,
      isEnrolled: isEnrolled,
      lessonsTaken: lessonsTaken,
      nextAction: nextAction ?? this.nextAction,
    );
  }

  bool get hasTrial => (trialType != null && trialValue > 0);

  String get trialLabel {
    if (!hasTrial) return '';
    final t = trialType?.toLowerCase();
    if (t == 'days' || t == 'day') return '${trialValue}d trial';
    if (t == 'percentage' || t == 'percent') return 'Trial $trialValue%';
    return 'Trial ${trialValue.toString()}';
  }

  double get discountedPrice =>
      discount > 0 ? cost * (1 - discount / 100) : cost;
  String get priceLabel => isFree ? 'FREE' : 'PAID';
}
