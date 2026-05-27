import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:linkschool/config/env_config.dart';
import 'package:linkschool/modules/model/explore/courses/category_model.dart';
import 'package:linkschool/modules/model/explore/courses/course_model.dart';
import 'package:linkschool/modules/explore/services/cache/explore_dashboard_cache.dart';

class CourseResponse {
  final int statusCode;
  final bool success;
  final String message;
  final List<CategoryModel> categories;
  final List<CourseModel> enrolledCourses;

  CourseResponse({
    required this.statusCode,
    required this.success,
    required this.message,
    required this.categories,
    this.enrolledCourses = const [],
  });

  factory CourseResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'];

    List<dynamic> programsList;
    List<dynamic> enrolledList;

    if (data is List) {
      programsList = data;
      enrolledList = const [];
    } else if (data is Map<String, dynamic>) {
      programsList = (data['programs'] as List<dynamic>?) ?? const [];
      final ec = data['enrolled_courses'];
      enrolledList = ec is Map<String, dynamic>
          ? (ec['courses'] as List<dynamic>?) ?? const []
          : const [];
    } else {
      programsList = const [];
      enrolledList = const [];
    }

    final categories = programsList
        .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
        .toList();

    final enrolledCourses = <CourseModel>[];
    for (final item in enrolledList) {
      try {
        enrolledCourses.add(CourseModel.fromJson(item as Map<String, dynamic>));
      } catch (_) {}
    }

    return CourseResponse(
      statusCode: json['statusCode'],
      success: json['success'] ?? false,
      message: json['message'] ?? '',
      categories: categories,
      enrolledCourses: enrolledCourses,
    );
  }
}

class CourseService {
  String get _baseUrl =>
      '${EnvConfig.apiBaseUrl}/public/learning/programs/content';

  Future<CourseResponse> _loadCachedOrThrow({
    int? profileId,
    String? dateOfBirth,
  }) async {
    final key = ExploreDashboardCache.coursesKey(
      profileId: profileId,
      dateOfBirth: dateOfBirth,
    );
    final cached = await ExploreDashboardCache.load(key);
    if (cached?.data is Map<String, dynamic>) {
      return CourseResponse.fromJson(Map<String, dynamic>.from(cached!.data));
    }
    throw Exception('No cached courses available');
  }

  Future<CourseResponse> getAllCategoriesAndCourses({
    int? profileId,
    String? dateOfBirth,
    bool allowNetwork = true,
  }) async {
    debugPrint('[CourseService] profileId=$profileId');
    if (!allowNetwork) {
      return _loadCachedOrThrow(profileId: profileId, dateOfBirth: dateOfBirth);
    }
    try {
      final uri = Uri.parse(_baseUrl).replace(queryParameters: {
        if (profileId != null) 'profile_id': profileId.toString(),
      });

      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'X-API-KEY': EnvConfig.apiKey,
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);

        if (jsonData['success'] != true) {
          throw Exception(
              jsonData['message'] ?? 'Failed to load categories and courses');
        }

        final key = ExploreDashboardCache.coursesKey(
          profileId: profileId,
          dateOfBirth: dateOfBirth,
        );
        await ExploreDashboardCache.save(key, jsonData);
        return CourseResponse.fromJson(jsonData);
      } else {
        throw Exception(
            'Failed to load categories and courses: ${response.statusCode}');
      }
    } catch (e) {
      try {
        return await _loadCachedOrThrow(
          profileId: profileId,
          dateOfBirth: dateOfBirth,
        );
      } catch (_) {
        throw Exception('Failed to load categories and courses: $e');
      }
    }
  }
}
