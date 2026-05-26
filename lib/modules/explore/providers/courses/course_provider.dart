import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:linkschool/modules/model/explore/courses/category_model.dart';
import 'package:linkschool/modules/model/explore/courses/course_model.dart';
import 'package:linkschool/modules/explore/services/courses/course_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:linkschool/modules/services/network/connectivity_service.dart';
import 'package:linkschool/modules/explore/services/cache/explore_dashboard_cache.dart';

class ExploreCourseProvider with ChangeNotifier {
  List<CategoryModel> _categories = [];
  bool _isLoading = false;
  String _errorMessage = '';
  int? _lastProfileId;
  String? _lastDateOfBirth;
  static const String _lastCacheKeyPref = 'courses_last_cache_key';

  // nextAction override map: cohortId → nextAction
  // Bridges the gap between enrollment and the next server-cache refresh.
  static const String _overridesKey = 'course_next_action_overrides';
  final Map<int, String> _nextActionOverrides = {};

  List<CategoryModel> get categories => _categories;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;

  List<CourseModel> get allCourses {
    List<CourseModel> courses = [];
    for (var category in _categories) {
      courses.addAll(category.courses);
    }
    return courses;
  }

  List<CourseModel> get allEnrolledCourses {
    final seen = <String>{};
    final result = <CourseModel>[];
    for (final category in _categories) {
      for (final course in category.enrolledCourses) {
        final key = '${course.cohortId}';
        if (seen.add(key)) result.add(course);
      }
    }
    return result;
  }

  CategoryModel? getCategoryById(int id) {
    try {
      return _categories.firstWhere((category) => category.id == id);
    } catch (e) {
      return null;
    }
  }

  List<CourseModel> getCoursesByCategoryId(int categoryId) {
    final category = getCategoryById(categoryId);
    return category?.courses ?? [];
  }

  CourseModel? getCourseById(int id) {
    for (var category in _categories) {
      try {
        return category.courses.firstWhere((course) => course.id == id);
      } catch (e) {
        continue;
      }
    }
    return null;
  }

  final CourseService _courseService = CourseService();

  void _applyResponse(CourseResponse response,
      {int? profileId, String? dateOfBirth}) {
    final programs = response.categories.reversed.toList();
    if (response.enrolledCourses.isNotEmpty) {
      _categories = [
        CategoryModel(
          id: -1,
          name: 'Enrolled Courses',
          description: '',
          courses: response.enrolledCourses,
          enrolledCourses: const [],
        ),
        ...programs,
      ];
    } else {
      _categories = programs;
    }
    _lastProfileId = profileId;
    _lastDateOfBirth = dateOfBirth;

    _clearStaleOverrides(); // drop overrides where server already caught up
    _applyNextActionOverrides();
  }

  // ---------------------------------------------------------------------------
  // nextAction overrides
  // ---------------------------------------------------------------------------

  /// Immediately update the cached nextAction for a cohort after enrollment or
  /// payment, so the card reflects the new state before the next server fetch.
  void overrideNextAction(int cohortId, String nextAction) {
    _nextActionOverrides[cohortId] = nextAction;
    _applyNextActionOverrides();
    _persistNextActionOverrides();
    notifyListeners();
  }

  /// Apply stored overrides on top of the in-memory category/course list.
  void _applyNextActionOverrides() {
    if (_nextActionOverrides.isEmpty) return;
    _categories = _categories.map((cat) {
      final updatedCourses = cat.courses.map((c) {
        final override =
            c.cohortId != null ? _nextActionOverrides[c.cohortId] : null;
        return override != null ? c.copyWith(nextAction: override) : c;
      }).toList();
      final updatedEnrolled = cat.enrolledCourses.map((c) {
        final override =
            c.cohortId != null ? _nextActionOverrides[c.cohortId] : null;
        return override != null ? c.copyWith(nextAction: override) : c;
      }).toList();
      return cat.copyWith(
          courses: updatedCourses, enrolledCourses: updatedEnrolled);
    }).toList();
  }

  /// Remove overrides for cohorts where the server has already returned a
  /// non-description nextAction — the server has caught up, override is redundant.
  void _clearStaleOverrides() {
    if (_nextActionOverrides.isEmpty) return;
    bool changed = false;
    for (final cat in _categories) {
      for (final course in [...cat.courses, ...cat.enrolledCourses]) {
        final cohortId = course.cohortId;
        if (cohortId != null &&
            _nextActionOverrides.containsKey(cohortId) &&
            course.nextAction != null &&
            course.nextAction != 'description') {
          _nextActionOverrides.remove(cohortId);
          changed = true;
        }
      }
    }
    if (changed) _persistNextActionOverrides();
  }

  Future<void> _loadNextActionOverrides() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_overridesKey);
      if (raw == null) return;
      final map = json.decode(raw) as Map<String, dynamic>;
      _nextActionOverrides.addAll(
        map.map((k, v) => MapEntry(int.parse(k), v as String)),
      );
      if (_nextActionOverrides.isNotEmpty && _categories.isNotEmpty) {
        _applyNextActionOverrides();
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _persistNextActionOverrides() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_nextActionOverrides.isEmpty) {
        await prefs.remove(_overridesKey);
        return;
      }
      final map = _nextActionOverrides.map((k, v) => MapEntry(k.toString(), v));
      await prefs.setString(_overridesKey, json.encode(map));
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Silent background refresh
  // ---------------------------------------------------------------------------

  /// Refresh courses from the server without showing a loading indicator.
  /// Call after returning from any course screen so nextAction stays fresh.
  void silentRefresh({int? profileId, String? dateOfBirth}) {
    fetchCategoriesAndCourses(
      profileId: profileId,
      dateOfBirth: dateOfBirth,
      showLoading: false,
      forceRefresh: true,
    );
  }

  ExploreCourseProvider() {
    // Pre-hydrate persisted cache as early as possible (no loading UI).
    Future.microtask(_hydrateFromPersistedCache);
    Future.microtask(_loadNextActionOverrides);
  }

  Future<void> _hydrateFromPersistedCache() async {
    if (_categories.isNotEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getInt('active_profile_id');
      final savedDob = prefs.getString('active_profile_dob');

      try {
        final cachedResponse = await _courseService.getAllCategoriesAndCourses(
          profileId: savedId,
          dateOfBirth: savedDob,
          allowNetwork: false,
        );
        _applyResponse(cachedResponse,
            profileId: savedId, dateOfBirth: savedDob);
        _errorMessage = '';
        notifyListeners();
        return;
      } catch (_) {
        final lastKey = prefs.getString(_lastCacheKeyPref);
        if (lastKey != null && lastKey.isNotEmpty) {
          final loaded = await _loadCachedByKey(lastKey);
          if (loaded) {
            _errorMessage = '';
            notifyListeners();
          }
        }
      }
    } catch (_) {
      // Ignore hydrate errors; normal fetch path will handle.
    }
  }

  /// Check if cached data is still valid
  bool _isCacheValid(int? profileId, String? dateOfBirth) {
    if (_categories.isEmpty) return false;

    // Check if profile parameters have changed
    if (_lastProfileId != profileId || _lastDateOfBirth != dateOfBirth) {
      return false;
    }

    return true;
  }

  Future<void> fetchCategoriesAndCourses({
    int? profileId,
    String? dateOfBirth,
    bool showLoading = true,
    bool forceRefresh = false,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      int? usedProfileId = profileId;
      String? usedDob = dateOfBirth;

      final savedId = prefs.getInt('active_profile_id');
      final savedDob = prefs.getString('active_profile_dob');

      usedProfileId ??= savedId;
      usedDob ??= savedDob;

      if (profileId != null) await prefs.setInt('active_profile_id', profileId);
      if (dateOfBirth != null)
        await prefs.setString('active_profile_dob', dateOfBirth);

      // Explicitly load persisted cache first (cold start / empty state).
      if (!forceRefresh && _categories.isEmpty) {
        try {
          final cachedResponse =
              await _courseService.getAllCategoriesAndCourses(
            profileId: usedProfileId,
            dateOfBirth: usedDob,
            allowNetwork: false,
          );
          _applyResponse(cachedResponse,
              profileId: usedProfileId, dateOfBirth: usedDob);
          _errorMessage = '';
          notifyListeners();
        } catch (_) {
          // If key-specific cache misses, try last known cache key.
          final lastKey = prefs.getString(_lastCacheKeyPref);
          if (lastKey != null && lastKey.isNotEmpty) {
            final loaded = await _loadCachedByKey(lastKey);
            if (loaded) {
              _errorMessage = '';
              notifyListeners();
            }
          }
        }
      }

      final hasValidCache = _isCacheValid(usedProfileId, usedDob);
      final hasAnyCache = _categories.isNotEmpty;

      if (showLoading && !hasAnyCache) {
        _isLoading = true;
        _errorMessage = '';
        notifyListeners();
      }

      final isOnline = await ConnectivityService.isOnline();
      if (!isOnline && _categories.isNotEmpty) {
        _isLoading = false;
        _errorMessage = 'You are offline. Showing saved courses.';
        notifyListeners();
        return;
      }

      // If we already have valid cache, keep UI responsive and refresh silently.
      if (!forceRefresh && hasValidCache && showLoading) {
        _isLoading = false;
        notifyListeners();
      }

      final response = await _courseService.getAllCategoriesAndCourses(
        profileId: usedProfileId,
        dateOfBirth: usedDob,
        allowNetwork: isOnline,
      );

      _applyResponse(response, profileId: usedProfileId, dateOfBirth: usedDob);
      final cacheKey = ExploreDashboardCache.coursesKey(
        profileId: usedProfileId,
        dateOfBirth: usedDob,
      );
      await prefs.setString(_lastCacheKeyPref, cacheKey);
      _errorMessage = isOnline ? '' : 'You are offline. Showing saved courses.';
    } catch (e) {
      final isOnline = await ConnectivityService.isOnline();
      _errorMessage = isOnline
          ? 'Network error. Please try again.'
          : 'No internet connection. Connect and try again.';
    } finally {
      if (showLoading) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  Future<bool> _loadCachedByKey(String key) async {
    try {
      final cached = await ExploreDashboardCache.load(key);
      if (cached?.data is Map<String, dynamic>) {
        final response = CourseResponse.fromJson(
          Map<String, dynamic>.from(cached!.data),
        );
        _applyResponse(response);
        return true;
      }
    } catch (e) {
      // Intentionally ignored.
    }
    return false;
  }

  /// Force refresh data (for pull-to-refresh)
  Future<void> refresh({
    int? profileId,
    String? dateOfBirth,
  }) async {
    return fetchCategoriesAndCourses(
      profileId: profileId,
      dateOfBirth: dateOfBirth,
      showLoading: true,
      forceRefresh: true,
    );
  }

  /// Clear cache and force next fetch
  void invalidateCache() {
    _lastProfileId = null;
    _lastDateOfBirth = null;
  }

  Future<void> clearPersistedProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('active_profile_id');
    await prefs.remove('active_profile_name');
    await prefs.remove('active_profile_dob');
    invalidateCache(); // Also clear cache when clearing profile
  }
}
