import 'package:flutter/material.dart';
import 'package:linkschool/modules/model/cbt_user_model.dart';
import 'package:linkschool/modules/model/explore/courses/category_model.dart';
import 'package:linkschool/modules/model/explore/courses/course_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Deterministic palette — any category name hashes to a consistent color.
const _categoryColorPalette = [
  Color(0xFF6366F1),
  Color(0xFFEC4899),
  Color(0xFF10B981),
  Color(0xFF8B5CF6),
  Color(0xFFEF4444),
  Color(0xFFF59E0B),
  Color(0xFF06B6D4),
  Color(0xFF0EA5E9),
  Color(0xFF84CC16),
  Color(0xFFF97316),
];

class ExploreCoursesController {
  CbtUserProfile? activeProfile;
  bool isBootstrapping = false;
  bool isNavigating = false;
  bool isShowingAccountSwitcher = false;
  int? pressedCourseId;
  int? loadingCourseId;

  CourseModel? _pendingCourse;
  CategoryModel? _pendingCategory;

  CourseModel? get pendingCourse => _pendingCourse;
  CategoryModel? get pendingCategory => _pendingCategory;

  void setPendingCourse(CourseModel course, CategoryModel category) {
    _pendingCourse = course;
    _pendingCategory = category;
  }

  void clearPendingCourse() {
    _pendingCourse = null;
    _pendingCategory = null;
  }

  // --- Data transformation ---

  List<CategoryModel> filteredCategories(
    List<CategoryModel> all,
    String query,
    Set<int> selectedIds,
  ) {
    final enrolledBucket = all.where((c) => c.id == -1).toList();
    final programs = all.where((c) => c.id != -1).toList();

    var result = selectedIds.isEmpty
        ? List<CategoryModel>.from(programs)
        : programs.where((c) => selectedIds.contains(c.id)).toList();

    if (query.isNotEmpty) {
      final lower = query.toLowerCase();
      result = result
          .map((cat) {
            final matching = cat.courses
                .where((c) =>
                    c.courseName.toLowerCase().contains(lower) ||
                    c.description.toLowerCase().contains(lower))
                .toList();
            if (matching.isEmpty) return null;
            return CategoryModel(
              id: cat.id,
              name: cat.name,
              description: cat.description,
              imageUrl: cat.imageUrl,
              slug: cat.slug,
              courses: matching,
              enrolledCourses: cat.enrolledCourses,
            );
          })
          .whereType<CategoryModel>()
          .toList();
    }

    return [...enrolledBucket, ..._withEnrolledBucket(result)];
  }

  List<CategoryModel> _withEnrolledBucket(List<CategoryModel> categories) {
    final seen = <String>{};
    final enrolled = <CourseModel>[];
    for (final cat in categories) {
      for (final course in cat.enrolledCourses) {
        if (seen.add('${course.cohortId}')) enrolled.add(course);
      }
    }
    if (enrolled.isEmpty) return categories;
    return [
      CategoryModel(
        id: -1,
        name: 'Enrolled Courses',
        description: '',
        courses: enrolled,
        enrolledCourses: enrolled,
      ),
      ...categories,
    ];
  }

  // --- Static helpers ---

  static Color categoryColor(String name) {
    final index = name.hashCode.abs() % _categoryColorPalette.length;
    return _categoryColorPalette[index];
  }

  static String profileName(CbtUserProfile profile) {
    final first = profile.firstName?.trim() ?? '';
    final last = profile.lastName?.trim() ?? '';
    final full = '$first $last'.trim();
    if (full.isNotEmpty) return full;
    return profile.id != null ? 'Profile ${profile.id}' : 'Profile';
  }

  static String profileInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  static String userFirstName(CbtUserModel user) {
    final first = user.first_name?.trim();
    if (first != null && first.isNotEmpty) return first;
    final name = (user.name ?? '').trim();
    return name.isEmpty ? 'User' : name.split(' ').first;
  }

  static String userLastName(CbtUserModel user) {
    final last = user.last_name?.trim();
    if (last != null && last.isNotEmpty) return last;
    final name = (user.name ?? '').trim();
    final parts = name.split(' ').where((e) => e.isNotEmpty).toList();
    return parts.length <= 1 ? '' : parts.last;
  }

  // --- Persistence ---

  Future<void> saveActiveProfile(
    int? id, {
    String? birthDate,
    required VoidCallback onClearProviderCache,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (id != null) {
      await prefs.setInt('active_profile_id', id);
      if (activeProfile?.id == id) {
        await prefs.setString('active_profile_name', profileName(activeProfile!));
      }
      if (birthDate != null) {
        await prefs.setString('active_profile_dob', birthDate);
      } else {
        await prefs.remove('active_profile_dob');
      }
    } else {
      await prefs.remove('active_profile_id');
      await prefs.remove('active_profile_name');
      await prefs.remove('active_profile_dob');
      onClearProviderCache();
    }
  }

  Future<int?> loadActiveProfileId() async =>
      (await SharedPreferences.getInstance()).getInt('active_profile_id');

  Future<String?> loadActiveProfileDob() async =>
      (await SharedPreferences.getInstance()).getString('active_profile_dob');
}
