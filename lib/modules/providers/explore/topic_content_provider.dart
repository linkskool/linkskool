import 'package:flutter/material.dart';
import 'package:linkschool/modules/services/explore/subject_topic_sevice.dart';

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
}
