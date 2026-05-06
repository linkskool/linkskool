int _parseInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is bool) return value ? 1 : 0;
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String _stringValue(dynamic value, {String fallback = ''}) {
  final text = value?.toString().trim();
  if (text == null || text.isEmpty || text.toLowerCase() == 'null') {
    return fallback;
  }
  return text;
}

String? _optionalString(dynamic value) {
  final text = value?.toString().trim();
  if (text == null || text.isEmpty || text.toLowerCase() == 'null') {
    return null;
  }
  return text;
}

class CohortModel {
  final int id;
  final int programId;
  final int courseId;
  final String slug;
  final String courseName;
  final String title;
  final String description;
  final String courseDescription;
  final String benefits;
  final String? code;
  final String startDate;
  final String endDate;
  final String status;
  final String imageUrl;
  final int capacity;
  final String deliveryMode;
  final String zoomLink;
  final int isFree;
  final String trialType;
  final int trialValue;
  final String cost;
  final String learningType;
  final String? discount;
  final String? videoUrl;
  final String? instructorName;
  final String? enrollmentDeadline;
  final String createdAt;
  final String updatedAt;
  final bool hasEnrolled;
  final String? sponsor;
  final String? whatsappGroupLink;

  CohortModel({
    required this.id,
    required this.programId,
    required this.courseId,
    required this.slug,
    required this.courseName,
    required this.title,
    required this.description,
    required this.courseDescription,
    required this.benefits,
    this.code,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.imageUrl,
    required this.capacity,
    required this.deliveryMode,
    required this.zoomLink,
    required this.isFree,
    required this.trialType,
    required this.trialValue,
    required this.cost,
    required this.learningType,
    this.discount,
    this.videoUrl,
    this.instructorName,
    this.enrollmentDeadline,
    required this.createdAt,
    required this.updatedAt,
    this.hasEnrolled = false,
    this.sponsor,
    this.whatsappGroupLink,
  });

  factory CohortModel.fromJson(Map<String, dynamic> json) {
    return CohortModel(
      id: _parseInt(json['id']),
      programId: _parseInt(json['program_id']),
      courseId: _parseInt(json['course_id']),
      slug: _stringValue(json['slug']),
      courseName: _stringValue(json['course_name']),
      title: _stringValue(json['title']),
      description: _stringValue(json['description']),
      courseDescription: _stringValue(json['course_description'],
          fallback: _stringValue(json['description'])),
      benefits: _stringValue(json['benefits']),
      code: _optionalString(json['code']),
      startDate: _stringValue(json['start_date']),
      endDate: _stringValue(json['end_date']),
      status: _stringValue(json['status']),
      imageUrl: _stringValue(json['image_url']),
      capacity: _parseInt(json['capacity']),
      deliveryMode: _stringValue(json['delivery_mode']),
      zoomLink: _stringValue(json['zoom_link']),
      isFree: _parseInt(json['is_free']),
      trialType: _stringValue(json['trial_type']),
      trialValue: _parseInt(json['trial_value']),
      cost: _stringValue(json['cost']),
      learningType: _stringValue(json['learning_type']),
      discount: _optionalString(json['discount']),
      videoUrl: _optionalString(json['video_url']),
      instructorName: _optionalString(json['instructor_name']),
      enrollmentDeadline: _optionalString(json['enrollment_deadline']),
      createdAt: _stringValue(json['created_at']),
      updatedAt: _stringValue(json['updated_at']),
      hasEnrolled: json['has_enrolled'] == true || json['has_enrolled'] == 1,
      sponsor:
          _optionalString(json['sponsor']) ?? _optionalString(json['provider']),
      whatsappGroupLink: _optionalString(json['whatsapp_group_link']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'program_id': programId,
      'course_id': courseId,
      'slug': slug,
      'course_name': courseName,
      'title': title,
      'description': description,
      'course_description': courseDescription,
      'benefits': benefits,
      'code': code,
      'start_date': startDate,
      'end_date': endDate,
      'status': status,
      'image_url': imageUrl,
      'capacity': capacity,
      'delivery_mode': deliveryMode,
      'zoom_link': zoomLink,
      'is_free': isFree,
      'trial_type': trialType,
      'trial_value': trialValue,
      'cost': cost,
      'learning_type': learningType,
      'discount': discount,
      'video_url': videoUrl,
      'instructor_name': instructorName,
      'enrollment_deadline': enrollmentDeadline,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'has_enrolled': hasEnrolled,
      'sponsor': sponsor,
      'whatsapp_group_link': whatsappGroupLink,
    };
  }
}

class CohortResponseModel {
  final int statusCode;
  final bool success;
  final String message;
  final CohortModel? data;

  CohortResponseModel({
    required this.statusCode,
    required this.success,
    required this.message,
    required this.data,
  });

  factory CohortResponseModel.fromJson(Map<String, dynamic> json) {
    return CohortResponseModel(
      statusCode: json['statusCode'] ?? 200,
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      data: json['data'] != null ? CohortModel.fromJson(json['data']) : null,
    );
  }
}
