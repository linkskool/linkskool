import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class StudyTopicLearningSnapshot {
  final int currentSectionIndex;
  final int currentSubsectionIndex;
  final List<String> completedSectionQuizzes;
  final Map<String, Map<int, int>> answersByQuizKey;
  final Map<String, int> scoresByQuizKey;
  final bool finalQuizCompleted;

  const StudyTopicLearningSnapshot({
    required this.currentSectionIndex,
    required this.currentSubsectionIndex,
    required this.completedSectionQuizzes,
    required this.answersByQuizKey,
    required this.scoresByQuizKey,
    required this.finalQuizCompleted,
  });

  factory StudyTopicLearningSnapshot.empty() {
    return const StudyTopicLearningSnapshot(
      currentSectionIndex: 0,
      currentSubsectionIndex: 0,
      completedSectionQuizzes: <String>[],
      answersByQuizKey: <String, Map<int, int>>{},
      scoresByQuizKey: <String, int>{},
      finalQuizCompleted: false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'current_section_index': currentSectionIndex,
      'current_subsection_index': currentSubsectionIndex,
      'completed_section_quizzes': completedSectionQuizzes,
      'answers_by_quiz_key': answersByQuizKey.map(
        (quizKey, answers) => MapEntry(
          quizKey,
          answers.map(
            (questionIndex, answerIndex) =>
                MapEntry(questionIndex.toString(), answerIndex),
          ),
        ),
      ),
      'scores_by_quiz_key': scoresByQuizKey,
      'final_quiz_completed': finalQuizCompleted,
    };
  }

  factory StudyTopicLearningSnapshot.fromJson(Map<String, dynamic> json) {
    final completedSectionQuizzes =
        (json['completed_section_quizzes'] as List<dynamic>?)
                ?.map((value) => value?.toString().trim())
                .whereType<String>()
                .where((value) => value.isNotEmpty)
                .toList(growable: false) ??
            const <String>[];

    final answersByQuizKey = <String, Map<int, int>>{};
    final rawAnswers = json['answers_by_quiz_key'];
    if (rawAnswers is Map) {
      rawAnswers.forEach((quizKey, answers) {
        if (answers is Map) {
          final parsedAnswers = <int, int>{};
          answers.forEach((questionKey, answerValue) {
            final questionIndex = int.tryParse(questionKey.toString());
            final answerIndex = answerValue is num ? answerValue.toInt() : null;
            if (questionIndex == null || answerIndex == null) {
              return;
            }
            parsedAnswers[questionIndex] = answerIndex;
          });
          if (parsedAnswers.isNotEmpty) {
            answersByQuizKey[quizKey.toString()] = parsedAnswers;
          }
        }
      });
    }

    final scoresByQuizKey = <String, int>{};
    final rawScores = json['scores_by_quiz_key'];
    if (rawScores is Map) {
      rawScores.forEach((quizKey, scoreValue) {
        if (scoreValue is num) {
          scoresByQuizKey[quizKey.toString()] = scoreValue.toInt();
        }
      });
    }

    return StudyTopicLearningSnapshot(
      currentSectionIndex: json['current_section_index'] is num
          ? (json['current_section_index'] as num).toInt()
          : 0,
      currentSubsectionIndex: json['current_subsection_index'] is num
          ? (json['current_subsection_index'] as num).toInt()
          : 0,
      completedSectionQuizzes: completedSectionQuizzes,
      answersByQuizKey: answersByQuizKey,
      scoresByQuizKey: scoresByQuizKey,
      finalQuizCompleted: json['final_quiz_completed'] == true,
    );
  }
}

class StudyTopicLearningStore {
  static String keyForTopic(String topicKey) =>
      'study_topic_learning_$topicKey';

  Future<StudyTopicLearningSnapshot> load(String topicKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(keyForTopic(topicKey));
    if (raw == null || raw.isEmpty) {
      return StudyTopicLearningSnapshot.empty();
    }

    try {
      final decoded = json.decode(raw);
      if (decoded is Map<String, dynamic>) {
        return StudyTopicLearningSnapshot.fromJson(decoded);
      }
      if (decoded is Map) {
        return StudyTopicLearningSnapshot.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }
    } catch (_) {
      // Ignore corrupted cache and rebuild from scratch.
    }

    return StudyTopicLearningSnapshot.empty();
  }

  Future<void> save(
      String topicKey, StudyTopicLearningSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        keyForTopic(topicKey), json.encode(snapshot.toJson()));
  }

  Future<void> clear(String topicKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyForTopic(topicKey));
  }
}

class StudyTopicCompletionStore {
  static const String _completionKey = 'study_topic_completion_rates';

  String keyForTopic({int? topicId, String? topicName}) {
    if (topicId != null && topicId > 0) {
      return 'id:$topicId';
    }
    return 'name:${(topicName ?? '').trim().toUpperCase()}';
  }

  Future<void> saveCompletion({
    required int? topicId,
    required String topicName,
    required double completionPercent,
  }) async {
    final key = keyForTopic(topicId: topicId, topicName: topicName);
    if (key == 'name:') return;

    final prefs = await SharedPreferences.getInstance();
    final completions = await loadCompletions();
    completions[key] = completionPercent.clamp(0, 100).toDouble();
    await prefs.setString(_completionKey, json.encode(completions));
  }

  Future<Map<String, double>> loadCompletions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_completionKey);
    if (raw == null || raw.isEmpty) return <String, double>{};

    try {
      final decoded = json.decode(raw);
      if (decoded is! Map) return <String, double>{};

      final completions = <String, double>{};
      decoded.forEach((key, value) {
        final percent = value is num ? value.toDouble() : 0.0;
        completions[key.toString()] = percent.clamp(0, 100).toDouble();
      });
      return completions;
    } catch (_) {
      return <String, double>{};
    }
  }
}
