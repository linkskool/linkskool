import 'package:linkschool/modules/model/explore/courses/course_model.dart';

class CategoryModel {
  final int id;
  final String name;
  final String description;
  final String? imageUrl;
  final String? slug;
  final List<CourseModel> courses;
  final List<CourseModel> enrolledCourses;

  CategoryModel({
    required this.id,
    required this.name,
    required this.description,
    this.imageUrl,
    this.slug,
    required this.courses,
    this.enrolledCourses = const [],
  });

  CategoryModel copyWith({
    List<CourseModel>? courses,
    List<CourseModel>? enrolledCourses,
  }) {
    return CategoryModel(
      id: id,
      name: name,
      description: description,
      imageUrl: imageUrl,
      slug: slug,
      courses: courses ?? this.courses,
      enrolledCourses: enrolledCourses ?? this.enrolledCourses,
    );
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final int idVal = json['program_id'] ?? json['id'] ?? 0;
    final slugValue = json['slug']?.toString();

    return CategoryModel(
      id: idVal,
      name: json['name'] ?? "",
      description: json['description'] ?? "",
      imageUrl: json['image_url'],
      slug: slugValue,
      courses: (json['courses'] as List<dynamic>?)
              ?.map((item) => CourseModel.fromJson(item, programIdOverride: idVal))
              .toList() ??
          [],
      enrolledCourses: (json['enrolled_courses'] as List<dynamic>?)
              ?.map((item) => CourseModel.fromJson(item, programIdOverride: idVal))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'program_id': id,
      'name': name,
      'description': description,
      'image_url': imageUrl,
      'slug': slug,
      'courses': courses.map((course) => course.toJson()).toList(),
      'enrolled_courses': enrolledCourses.map((course) => course.toJson()).toList(),
    };
  }
}



