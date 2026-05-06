import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:linkschool/config/env_config.dart';
import 'package:linkschool/modules/model/explore/courses/category_model.dart';
import 'package:linkschool/modules/services/explore/cache/explore_dashboard_cache.dart';

class CourseResponse {
  final int statusCode;
  final bool success;
  final String message;
  final List<CategoryModel> categories;

  CourseResponse({
    required this.statusCode,
    required this.success,
    required this.message,
    required this.categories,
  });

  factory CourseResponse.fromJson(Map<String, dynamic> json) {
    return CourseResponse(
      statusCode: json['statusCode'],
      success: json['success'] ?? false,
      message: json['message'] ?? "",
      categories: (json['data'] as List<dynamic>?)
              ?.map((item) => CategoryModel.fromJson(item))
              .toList() ??
          [],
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
