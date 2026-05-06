import 'package:linkschool/modules/model/explore/courses/course_model.dart';

class ProgramCoursesResponseModel {
  final int statusCode;
  final bool success;
  final String message;
  final ProgramCoursesDataModel data;

  ProgramCoursesResponseModel({
    required this.statusCode,
    required this.success,
    required this.message,
    required this.data,
  });

  factory ProgramCoursesResponseModel.fromJson(Map<String, dynamic> json) {
    return ProgramCoursesResponseModel(
      statusCode: json['statusCode'] ?? 0,
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      data: ProgramCoursesDataModel.fromJson(
        Map<String, dynamic>.from(json['data'] ?? const {}),
      ),
    );
  }
}

class ProgramCoursesDataModel {
  final ProgramModel program;
  final List<CourseModel> courses;

  ProgramCoursesDataModel({
    required this.program,
    required this.courses,
  });

  factory ProgramCoursesDataModel.fromJson(Map<String, dynamic> json) {
    // Support both { program: {...}, courses: [...] } and flat program fields.
    final programMap = json['program'] is Map<String, dynamic>
        ? json['program'] as Map<String, dynamic>
        : json;
    final program = ProgramModel.fromJson(Map<String, dynamic>.from(programMap));

    final rawCourses =
        (json['courses'] as List<dynamic>?) ?? const <dynamic>[];
    final courses = <CourseModel>[];
    for (final item in rawCourses) {
      try {
        courses.add(CourseModel.fromJson(
          Map<String, dynamic>.from(item as Map),
          programIdOverride: program.id,
        ));
      } catch (_) {}
    }

    return ProgramCoursesDataModel(program: program, courses: courses);
  }
}

class ProgramModel {
  final int id;
  final String slug;
  final String name;
  final String description;
  final String? imageUrl;
  final String? shortname;

  ProgramModel({
    required this.id,
    required this.slug,
    required this.name,
    required this.description,
    this.imageUrl,
    this.shortname,
  });

  factory ProgramModel.fromJson(Map<String, dynamic> json) {
    return ProgramModel(
      id: json['id'] ?? 0,
      slug: json['slug']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
      shortname: json['shortname']?.toString(),
    );
  }
}

class ProgramCourseModel {
  final int courseId;
  final String courseName;
  final String description;
  final String? imageUrl;
  final String? startDate;
  final ProgramCourseCohortModel? cohort;

  ProgramCourseModel({
    required this.courseId,
    required this.courseName,
    required this.description,
    this.imageUrl,
    this.startDate,
    this.cohort,
  });

  factory ProgramCourseModel.fromJson(Map<String, dynamic> json) {
    return ProgramCourseModel(
      courseId: json['course_id'] ?? 0,
      courseName: json['course_name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
      startDate: json['start_date']?.toString(),
      cohort: json['cohort'] is Map<String, dynamic>
          ? ProgramCourseCohortModel.fromJson(
              Map<String, dynamic>.from(json['cohort'] as Map),
            )
          : null,
    );
  }

  CourseModel toCourseModel({int? programId}) {
    final cohortSlug = cohort?.slug?.trim();
    if (cohortSlug == null || cohortSlug.isEmpty) {
      throw const FormatException('Course cohort slug is required');
    }

    return CourseModel(
      id: courseId,
      programId: programId,
      courseName: courseName,
      description: description,
      imageUrl: imageUrl ?? '',
      cohortId: cohort?.cohortId,
      isFree: cohort?.isFree ?? false,
      trialType: cohort?.trialType,
      trialValue: cohort?.trialValue ?? 0,
      cost: cohort?.cost ?? 0,
      isEnrolled: false,
      lessonsTaken: null,
      slug: cohortSlug,
      discount: cohort?.discount ?? 0,
      learningType: cohort?.learningType,
      cohortStartDate: startDate,
    );
  }
}

class ProgramCourseCohortModel {
  final int cohortId;
  final String? slug;
  final String? title;
  final int discount;
  final double cost;
  final String? trialType;
  final int trialValue;
  final bool isFree;
  final String? learningType;

  ProgramCourseCohortModel({
    required this.cohortId,
    this.slug,
    this.title,
    required this.discount,
    required this.cost,
    this.trialType,
    required this.trialValue,
    required this.isFree,
    this.learningType,
  });

  factory ProgramCourseCohortModel.fromJson(Map<String, dynamic> json) {
    double parseCost(dynamic val) {
      if (val == null) return 0.0;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString()) ?? 0.0;
    }

    return ProgramCourseCohortModel(
      cohortId: json['cohort_id'] ?? 0,
      slug: json['slug']?.toString(),
      title: json['title']?.toString(),
      discount: json['discount'] is int
          ? json['discount'] as int
          : int.tryParse(json['discount']?.toString() ?? '0') ?? 0,
      cost: parseCost(json['cost']),
      trialType: json['trial_type']?.toString(),
      trialValue: json['trial_value'] is int
          ? json['trial_value'] as int
          : int.tryParse(json['trial_value']?.toString() ?? '0') ?? 0,
      isFree: json['is_free'] == true || json['is_free'] == 1,
      learningType: json['learning_type']?.toString(),
    );
  }
}
