import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:linkschool/modules/model/explore/study/topic_model.dart';
import 'package:linkschool/config/env_config.dart';

class SubjectTopicsService {
  final String _baseUrl = "https://linkskool.net/api/v3/public/cbt/study";

  Future<List<TopicCategory>> fetchTopics({
    required int courseId,
    required int examTypeId,
  }) async {
    try {
      final apiKey = EnvConfig.apiKey;

      if (apiKey.isEmpty) {
        throw Exception("API KEY not found");
      }

      final url =
          "$_baseUrl/exam-types/$examTypeId/courses/$courseId/topics";

      final response = await http.get(
        Uri.parse(url),
        headers: {
          "Accept": "application/json",
          "X-API-KEY": apiKey,
        },
      );

      if (response.statusCode != 200) {
        throw Exception("Failed: ${response.body}");
      }

      final decoded = json.decode(response.body) as Map<String, dynamic>;
      final data = decoded['data'] as List? ?? [];
      return data
          .map((e) => TopicCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception("Error fetching Topics: $e");
    }
  }

  Future<Map<String, dynamic>> fetchTopicContent({
    required int topicId,
  }) async {
    try {
      final apiKey = EnvConfig.apiKey;

      if (apiKey.isEmpty) {
        throw Exception("API KEY not found");
      }

      final url = "$_baseUrl/topics/$topicId/content";

      final response = await http.get(
        Uri.parse(url),
        headers: {
          "Accept": "application/json",
          "X-API-KEY": apiKey,
        },
      );

      if (response.statusCode != 200) {
        throw Exception("Failed: ${response.body}");
      }

      debugPrint('[SubjectTopicsService] status: ${response.statusCode}');
      debugPrint('[SubjectTopicsService] body: ${response.body}');

      return json.decode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw Exception("Error fetching Topic Content: $e");
    }
  }
}
