import 'package:flutter/material.dart';
import 'package:linkschool/modules/explore/services/courses/cohort_service.dart';
import 'package:linkschool/modules/model/explore/cohorts/cohort_model.dart';

class CohortProvider extends ChangeNotifier {
  final CohortService _cohortService;

  CohortModel? _cohort;
  bool _isLoading = false;
  String? _error;

  CohortProvider(this._cohortService);

  CohortModel? get cohort => _cohort;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void setError(String message) {
    _cohort = null;
    _isLoading = false;
    _error = message;
    notifyListeners();
  }

  Future<void> loadCohort(String slug) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _cohortService.fetchCohort(slug);
      if (response.success && response.data != null) {
        _cohort = response.data;
      } else {
        _error = response.message.isNotEmpty
            ? response.message
            : 'Failed to load cohort';
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  void clear() {
    _cohort = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}
