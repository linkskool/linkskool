import 'dart:math';

import 'package:flutter/material.dart';
import 'package:linkschool/modules/model/explore/study/study_topic_content_models.dart';
import 'package:linkschool/modules/model/explore/study/study_topic_content_parser.dart';
import 'package:linkschool/modules/model/explore/study/study_topic_key_utils.dart';
import 'package:linkschool/modules/explore/services/study_topic_learning_store.dart';

class StudyTopicLearningController extends ChangeNotifier {
  final Map<String, dynamic> response;
  final StudyTopicContentParser _parser;
  final StudyTopicLearningStore _store;

  StudyTopicContentBundle? _bundle;
  bool _initialized = false;
  bool _loading = true;
  String? _error;

  int _currentSectionIndex = 0;
  int _currentSubsectionIndex = 0;
  final Set<String> _completedSectionQuizzes = <String>{};
  final Map<String, Map<int, int>> _answersByQuizKey =
      <String, Map<int, int>>{};
  final Map<String, int> _scoresByQuizKey = <String, int>{};
  bool _finalQuizCompleted = false;

  late final String _topicKey;

  StudyTopicLearningController({
    required this.response,
    StudyTopicContentParser? parser,
    StudyTopicLearningStore? store,
  })  : _parser = parser ?? const StudyTopicContentParser(),
        _store = store ?? StudyTopicLearningStore();

  bool get initialized => _initialized;
  bool get loading => _loading;
  String? get error => _error;
  StudyTopicContentBundle get bundle => _bundle!;
  int get currentSectionIndex => _currentSectionIndex;
  int get currentSubsectionIndex => _currentSubsectionIndex;
  bool get showingCompletionPage =>
      _bundle != null && _currentSectionIndex >= _bundle!.sections.length;
  bool get finalQuizCompleted => _finalQuizCompleted;
  Set<String> get completedSectionQuizzes =>
      Set<String>.unmodifiable(_completedSectionQuizzes);

  StudyTopicSection? get currentSection {
    if (_bundle == null) return null;
    if (_currentSectionIndex < 0 ||
        _currentSectionIndex >= _bundle!.sections.length) {
      return null;
    }
    return _bundle!.sections[_currentSectionIndex];
  }

  bool get isAtLastSubsectionOfCurrentSection {
    final section = currentSection;
    if (section == null || section.subsections.isEmpty) return true;
    return _currentSubsectionIndex >= section.subsections.length - 1;
  }

  StudyTopicSection? sectionAt(int index) {
    if (_bundle == null) return null;
    if (index < 0 || index >= _bundle!.sections.length) return null;
    return _bundle!.sections[index];
  }

  bool get hasLessonVideo => _bundle?.lessonVideo != null;
  bool get hasSections => _bundle?.sections.isNotEmpty ?? false;

  int get totalPages => _bundle == null
      ? 0
      : _bundle!.sections.length + 1; // +1 for completion page

  String quizKeyForSection(StudyTopicSection section) => section.sectionKey;
  String get finalQuizKey => 'final';

  Future<void> initialize() async {
    if (_initialized) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _bundle = _parser.parse(response);
      if (_bundle == null) {
        throw Exception('No study content available.');
      }

      _topicKey = _buildTopicKey(_bundle!);
      final snapshot = await _store.load(_topicKey);
      _applySnapshot(snapshot);
      _initialized = true;
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void _applySnapshot(StudyTopicLearningSnapshot snapshot) {
    _currentSectionIndex =
        snapshot.currentSectionIndex.clamp(0, max(totalPages - 1, 0));
    final section = sectionAt(_currentSectionIndex);
    final maxSubIdx = (section != null && section.subsections.isNotEmpty)
        ? section.subsections.length - 1
        : 0;
    _currentSubsectionIndex =
        snapshot.currentSubsectionIndex.clamp(0, maxSubIdx);
    _completedSectionQuizzes
      ..clear()
      ..addAll(snapshot.completedSectionQuizzes);
    _answersByQuizKey
      ..clear()
      ..addAll(snapshot.answersByQuizKey);
    _scoresByQuizKey
      ..clear()
      ..addAll(snapshot.scoresByQuizKey);
    _finalQuizCompleted = snapshot.finalQuizCompleted;
  }

  // Every section with a non-empty quiz triggers a quiz after its content.
  bool shouldTriggerQuizForCurrentSection() {
    final section = currentSection;
    if (section == null || section.quiz.isEmpty) return false;
    return !_completedSectionQuizzes.contains(section.sectionKey);
  }

  Future<void> goToSection(int index, {int subsectionIndex = 0}) async {
    if (_bundle == null) return;

    final clamped = index.clamp(0, _bundle!.sections.length);
    final section = sectionAt(clamped);
    final maxSubIdx = (section != null && section.subsections.isNotEmpty)
        ? section.subsections.length - 1
        : 0;
    final clampedSubsectionIndex = subsectionIndex.clamp(0, maxSubIdx);
    if (_currentSectionIndex == clamped &&
        _currentSubsectionIndex == clampedSubsectionIndex) {
      return;
    }

    _currentSectionIndex = clamped;
    _currentSubsectionIndex = clampedSubsectionIndex;
    await _persist();
    notifyListeners();
  }

  Future<void> markSectionQuizCompleted({
    required StudyTopicSection section,
    required StudyTopicQuizResult result,
  }) async {
    _completedSectionQuizzes.add(section.sectionKey);
    _answersByQuizKey[result.quizKey] = result.answers;
    _scoresByQuizKey[result.quizKey] = result.correctCount;
    await _persist();
    notifyListeners();
  }

  Future<void> markFinalQuizCompleted(StudyTopicQuizResult result) async {
    _finalQuizCompleted = true;
    _answersByQuizKey[result.quizKey] = result.answers;
    _scoresByQuizKey[result.quizKey] = result.correctCount;
    await _persist();
    notifyListeners();
  }

  Future<void> clearProgress() async {
    _currentSectionIndex = 0;
    _currentSubsectionIndex = 0;
    _completedSectionQuizzes.clear();
    _answersByQuizKey.clear();
    _scoresByQuizKey.clear();
    _finalQuizCompleted = false;
    await _store.clear(_topicKey);
    notifyListeners();
  }

  Map<int, int> answersForQuiz(String quizKey) {
    return Map<int, int>.unmodifiable(_answersByQuizKey[quizKey] ?? const {});
  }

  int? scoreForQuiz(String quizKey) {
    return _scoresByQuizKey[quizKey];
  }

  Future<void> _persist() async {
    if (!_initialized) return;
    await _store.save(
      _topicKey,
      StudyTopicLearningSnapshot(
        currentSectionIndex: _currentSectionIndex,
        currentSubsectionIndex: _currentSubsectionIndex,
        completedSectionQuizzes:
            _completedSectionQuizzes.toList(growable: false),
        answersByQuizKey: _answersByQuizKey,
        scoresByQuizKey: _scoresByQuizKey,
        finalQuizCompleted: _finalQuizCompleted,
      ),
    );
  }

  String _buildTopicKey(StudyTopicContentBundle bundle) {
    if (bundle.topicId != null) {
      return 'topic_${bundle.topicId}';
    }

    final signature = <Object?>[
      bundle.topicName.trim(),
      bundle.courseName.trim(),
      bundle.categoryName.trim(),
      bundle.sections.length,
      bundle.finalQuiz.length,
    ];

    return buildStudyStableKey('topic', signature);
  }

  String performanceLabelForScore(int correctCount, int totalQuestions) {
    if (totalQuestions == 0) return 'No questions';
    final ratio = correctCount / totalQuestions;
    if (ratio >= 0.85) return 'Excellent';
    if (ratio >= 0.65) return 'Good';
    if (ratio >= 0.45) return 'Keep going';
    return 'Needs improvement';
  }
}
