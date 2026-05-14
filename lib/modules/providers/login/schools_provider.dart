import 'package:flutter/material.dart';
import 'package:linkschool/modules/model/login/schools_model.dart';
import 'package:linkschool/modules/services/login/schools_service.dart';

class SchoolProvider with ChangeNotifier {
  final SchoolService _schoolService = SchoolService();

  List<School> _schools = [];
  List<School> get schools => _schools;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  Future<void> fetchSchools() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _schools = await _schoolService.fetchSchools();
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  List<School> searchSchools(String query) {
    final normalizedQuery = _normalize(query);
    if (normalizedQuery.isEmpty) return _schools;

    final queryParts = normalizedQuery.split(' ');
    final rankedMatches = <({School school, int rank})>[];

    for (final school in _schools) {
      final name = _normalize(school.schoolName);

      if (!queryParts.every(name.contains)) continue;

      rankedMatches.add((
        school: school,
        rank: _matchRank(
          query: normalizedQuery,
          name: name,
        ),
      ));
    }

    rankedMatches.sort((first, second) {
      final rankComparison = first.rank.compareTo(second.rank);
      if (rankComparison != 0) return rankComparison;

      return first.school.schoolName
          .toLowerCase()
          .compareTo(second.school.schoolName.toLowerCase());
    });

    return rankedMatches.map((match) => match.school).toList();
  }

  String _normalize(String value) {
    return value.toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  int _matchRank({
    required String query,
    required String name,
  }) {
    if (name == query) return 0;
    if (name.startsWith(query)) return 1;
    if (name.contains(query)) return 2;
    return 3;
  }
}
