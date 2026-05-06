import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:linkschool/config/env_config.dart';
import 'package:linkschool/modules/model/explore/cohorts/cohort_model.dart';

class CohortService {
  String get _baseUrl => '${EnvConfig.apiBaseUrl}/public/learning/cohorts';

  Future<CohortResponseModel> fetchCohort(String slug) async {
    final apiKey = EnvConfig.apiKey;
    if (apiKey.isEmpty) throw Exception('API key not found');

    final uri = Uri.parse('$_baseUrl/${Uri.encodeComponent(slug)}');
    final response = await http.get(uri, headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-API-KEY': apiKey,
    });

    print('[CohortService] url: $uri');
    print('[CohortService] status: ${response.statusCode}');
    print('[CohortService] body: ${response.body}');

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      final normalized = _normalize(Map<String, dynamic>.from(decoded as Map));
      return CohortResponseModel.fromJson(normalized);
    }
    throw Exception('Failed to fetch cohort: ${response.statusCode}');
  }

  Map<String, dynamic> _normalize(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is! Map<String, dynamic>) return json;

    final cohortRaw = data['cohort'];
    final courseRaw = data['course'];
    final programRaw = data['program'];

    if (cohortRaw is! Map<String, dynamic>) return json;

    final cohort = Map<String, dynamic>.from(cohortRaw);
    final merged = <String, dynamic>{...cohort};

    // cohortId (camelCase from server) → id
    merged['id'] = cohort['cohortId'] ?? cohort['id'];
    // camelCase enrollment flag
    merged['has_enrolled'] = cohort['hasEnrolled'] ?? false;

    if (courseRaw is Map<String, dynamic>) {
      final course = Map<String, dynamic>.from(courseRaw);
      merged.putIfAbsent(
          'course_id', () => course['courseId'] ?? course['course_id']);
      merged.putIfAbsent(
          'course_name', () => course['courseName'] ?? course['course_name']);
      // Always store the full course description separately
      merged['course_description'] = course['description'];
      // Cohort description falls back to course description when null
      if (merged['description'] == null) {
        merged['description'] = course['description'];
      }
      final courseImage = course['image_url']?.toString().trim();
      if (courseImage != null && courseImage.isNotEmpty) {
        merged['image_url'] = courseImage;
      }
      merged.putIfAbsent('video_url', () => course['video_url']);
    }

    if (programRaw is Map<String, dynamic>) {
      final program = Map<String, dynamic>.from(programRaw);
      merged.putIfAbsent(
          'program_id', () => program['id'] ?? program['program_id']);
      merged.putIfAbsent(
          'provider', () => program['sponsor'] ?? program['name']);
      merged.putIfAbsent(
          'sponsor', () => program['sponsor'] ?? program['name']);
      merged.putIfAbsent(
          'whatsapp_group_link', () => program['whatsapp_group_link']);
    }

    return <String, dynamic>{...json, 'data': merged};
  }
}
