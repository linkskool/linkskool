import 'package:flutter/material.dart';
import 'package:linkschool/modules/model/explore/courses/course_model.dart';
import 'package:linkschool/modules/model/explore/courses/program_courses_model.dart';
import 'package:linkschool/modules/services/explore/courses/program_courses_service.dart';

class ProgramCoursesProvider with ChangeNotifier {
  final ProgramCoursesService _service;

  ProgramCoursesProvider(this._service);

  ProgramModel? _program;
  List<CourseModel> _courses = [];
  bool _isLoading = false;
  String _errorMessage = '';
  final Map<int, String> _nextActionOverrides = {};

  ProgramModel? get program => _program;
  List<CourseModel> get courses => _courses;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  Future<void> fetchBySlug(String slug, {int? profileId}) async {
    final trimmedSlug = slug.trim();
    if (trimmedSlug.isEmpty) {
      _program = null;
      _courses = [];
      _errorMessage = 'Program slug is required';
      notifyListeners();
      return;
    }

    try {
      _isLoading = true;
      _errorMessage = '';
      _program = null;
      _courses = [];
      _nextActionOverrides.clear();
      notifyListeners();

      final response = await _service.fetchProgramContentBySlug(
        trimmedSlug,
        profileId: profileId,
      );
      _program = response.data.program;
      _courses = response.data.courses;
      _applyNextActionOverrides();
    } catch (e) {
      _program = null;
      _courses = [];
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Immediately update the cached nextAction for a course so the card
  /// reflects the new state before the next server fetch.
  void overrideNextAction(int cohortId, String nextAction) {
    _nextActionOverrides[cohortId] = nextAction;
    _applyNextActionOverrides();
    notifyListeners();
  }

  void _applyNextActionOverrides() {
    if (_nextActionOverrides.isEmpty) return;
    _courses = _courses.map((c) {
      final override =
          c.cohortId != null ? _nextActionOverrides[c.cohortId] : null;
      return override != null ? c.copyWith(nextAction: override) : c;
    }).toList();
  }

  void reset() {
    _program = null;
    _courses = [];
    _errorMessage = '';
    _nextActionOverrides.clear();
    notifyListeners();
  }
}
