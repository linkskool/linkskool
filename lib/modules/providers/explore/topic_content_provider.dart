import 'package:flutter/material.dart';
import 'package:linkschool/modules/services/explore/subject_topic_sevice.dart';
import 'package:linkschool/modules/model/explore/study/study_topic_video_model.dart';
import 'package:linkschool/modules/model/explore/study/topic_content_response.dart'
    as study_content;

class TopicContentProvider extends ChangeNotifier {
  final SubjectTopicsService _service;

  Map<String, dynamic>? content;
  int? currentTopicId;
  bool loading = false;
  String? error;

  TopicContentProvider(this._service);

  Future<void> loadContent(int topicId) async {
    currentTopicId = topicId;
    content = null;
    error = null;
    loading = true;
    notifyListeners();

    try {
      content = await _service.fetchTopicContent(topicId: topicId);
    } catch (e) {
      error = e.toString();
    }

    loading = false;
    notifyListeners();
  }

  void reset() {
    content = null;
    currentTopicId = null;
    error = null;
    loading = false;
    notifyListeners();
  }

  Map<String, dynamic>? get topicContent =>
      study_content.extractStudyTopicContent(content);

  bool get hasStudyTextSections => study_content.hasStudyTextSections(content);

  bool get hasStudyContent => study_content.hasStudyContent(content);

  StudyTopicVideo? get firstStudyVideo =>
      study_content.extractFirstStudyVideo(content);

  String? get firstStudyVideoUrl =>
      study_content.extractFirstStudyVideoUrl(content);
}
