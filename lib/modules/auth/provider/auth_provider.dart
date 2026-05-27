import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:linkschool/modules/auth/model/user.dart';
import 'package:linkschool/modules/auth/service/auth_service.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';
import 'package:linkschool/modules/services/api/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LoginSource {
  none,
  manual,
  silent,
}

class AuthProvider with ChangeNotifier {
  final AuthService _authService = locator<AuthService>();
  final _secureStorage = const FlutterSecureStorage();

  User? _user;
  String? _accessToken;
  bool _isLoggedIn = false;
  LoginSource _loginSource = LoginSource.none;
  Map<String, dynamic>? _settings;

  User? get user => _user;
  String? get token => _accessToken;
  bool get isLoggedIn => _isLoggedIn;
  LoginSource get loginSource => _loginSource;
  Map<String, dynamic>? get settings => _settings;

  Future<void> login(
    String username,
    String password,
    String schoolCode,
  ) async {
    try {
      final response = await _authService.login(username, password, schoolCode);
      if (response.success && response.data != null) {
        await _processLoginResponse(
          response.data!,
          loginSource: LoginSource.manual,
        );
        notifyListeners();
      } else {
        throw Exception(response.message);
      }
    } catch (e) {
      throw Exception('Login failed: $e');
    }
  }

  Future<void> _processLoginResponse(
    Map<String, dynamic> responseData, {
    required LoginSource loginSource,
  }) async {
    final userBox = Hive.box('userData');
    final convertedData = _deepConvertMap(responseData)!;

    await userBox.put('userData', convertedData);

    final userData = convertedData['data'] as Map<String, dynamic>;
    _user = User.fromJson(userData);
    _accessToken = convertedData['access_token'].toString();
    _isLoggedIn = true;
    _loginSource = loginSource;

    await _secureStorage.write(key: 'access_token', value: _accessToken);

    final rawRefreshToken = convertedData['refresh_token'].toString();
    await _secureStorage.write(key: 'refresh_token', value: rawRefreshToken);

    final db = convertedData['_db']?.toString();
    if (db == null || db.isEmpty) {
      throw Exception('Server did not return _db. Cannot establish session.');
    }
    await userBox.put('_db', db);

    if (userData.containsKey('settings')) {
      _settings = Map<String, dynamic>.from(userData['settings'] as Map);
      await userBox.put('settings', _settings);
    }

    await userBox.put('isLoggedIn', true);
    await userBox.put('role', _user!.role);

    final apiService = locator<ApiService>();
    apiService.setAuthToken(_accessToken!);
    apiService.setTokenRefresher(_doRefreshToken);

    await _saveRoleSpecificData(userData, userBox);
  }

  Future<void> _saveRoleSpecificData(
      Map<String, dynamic> userData, Box userBox) async {
    if (_user!.role == 'admin') {
      if (userData.containsKey('levels')) {
        await userBox.put('levels', userData['levels']);
      }
      if (userData.containsKey('classes')) {
        await userBox.put('classes', userData['classes']);
      }
      if (userData.containsKey('courses')) {
        await userBox.put('courses', userData['courses']);
      }
    } else if (_user!.role == 'staff') {
      if (userData.containsKey('form_classes')) {
        await userBox.put('form_classes', userData['form_classes']);
      }
      if (userData.containsKey('courses')) {
        final staffCourses = userData['courses'];
        await userBox.put('staff_courses', staffCourses);
        await userBox.put('courses', staffCourses);
      }
    } else if (_user!.role == 'student') {
      final profile = userData['profile'] ?? {};
      final studentId = profile['id']?.toString();

      debugPrint(
        '[AuthProvider] student auth data: '
        'userData=$userData, '
        'profile=$profile, '
        'settings=$_settings',
      );

      await userBox.put('student_profile', profile);
      await userBox.put('student_id', studentId);
      await userBox.put('student_name', profile['name']?.toString());
      await userBox.put('student_picture_url', profile['picture_url']);
      await userBox.put('class_id', profile['class_id']?.toString());
      await userBox.put('level_id', profile['level_id']?.toString());
      await userBox.put('class_name', profile['class_name']?.toString());
      await userBox.put('registration_no', profile['registration_no']);

      if (_settings != null) {
        await userBox.put('school_name', _settings!['school_name']?.toString());
        await userBox.put('current_year', _settings!['year'].toString());
        await userBox.put('current_term', _settings!['term']);
      }
    }
  }

  /// On app start: restore session from the stored access_token + cached user data.
  /// If the token is expired, ApiService will call _doRefreshToken on the first 401.
  Future<void> checkLoginStatus() async {
    try {
      final accessToken = await _secureStorage.read(key: 'access_token');
      final refreshToken = await _secureStorage.read(key: 'refresh_token');

      if (accessToken == null && refreshToken == null) {
        _resetState();
        notifyListeners();
        return;
      }

      final restored = await _restoreFromSavedSession(accessToken);
      if (!restored) {
        _resetState();
        notifyListeners();
      }
    } catch (e) {
      await _clearCorruptedSession();
    }
  }

  Future<bool> _restoreFromSavedSession(String? accessToken) async {
    final userBox = Hive.box('userData');
    final isLoggedIn = userBox.get('isLoggedIn', defaultValue: false) == true;
    final userData = userBox.get('userData');

    if (!isLoggedIn || userData == null || accessToken == null) return false;

    final userDataMap = _deepConvertMap(userData);
    if (userDataMap == null || !userDataMap.containsKey('data')) {
      await _clearCorruptedSession();
      return false;
    }

    final userDataContent = userDataMap['data'];
    if (userDataContent is! Map<String, dynamic>) {
      await _clearCorruptedSession();
      return false;
    }

    try {
      _user = User.fromJson(userDataContent);
      _accessToken = accessToken;
      _isLoggedIn = true;
      _loginSource = LoginSource.silent;

      final apiService = locator<ApiService>();
      apiService.setAuthToken(_accessToken!);
      apiService.setTokenRefresher(_doRefreshToken);

      final settings = userBox.get('settings');
      if (settings != null) {
        _settings = _deepConvertMap(settings);
      }

      notifyListeners();
      return true;
    } catch (e) {
      await _clearCorruptedSession();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _secureStorage.delete(key: 'access_token');
      await _secureStorage.delete(key: 'refresh_token');

      final userBox = Hive.box('userData');
      await userBox.clear();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      locator<ApiService>().setAuthToken('');
    } catch (_) {
    } finally {
      _resetState();
      notifyListeners();
    }
  }

  void _resetState() {
    _user = null;
    _accessToken = null;
    _isLoggedIn = false;
    _loginSource = LoginSource.none;
    _settings = null;
  }

  Map<String, dynamic>? _deepConvertMap(dynamic value) {
    if (value == null) return null;

    if (value is Map<String, dynamic>) {
      return value.map((key, val) => MapEntry(key, _deepConvertValue(val)));
    }

    if (value is Map) {
      return Map<String, dynamic>.from(
        value.map((key, val) => MapEntry(
              key.toString(),
              _deepConvertValue(val),
            )),
      );
    }

    return null;
  }

  dynamic _deepConvertValue(dynamic value) {
    if (value is Map) {
      return _deepConvertMap(value);
    } else if (value is List) {
      return value.map((item) => _deepConvertValue(item)).toList();
    }
    return value;
  }

  Future<void> _clearCorruptedSession() async {
    try {
      await _secureStorage.delete(key: 'access_token');
      await _secureStorage.delete(key: 'refresh_token');

      final userBox = Hive.box('userData');
      await userBox.clear();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (_) {
    } finally {
      _resetState();
      notifyListeners();
    }
  }

  Map<String, dynamic> getSettings() => _settings ?? {};

  List<Map<String, dynamic>> getLevels() =>
      _user?.levels.map((l) => l.toJson()).toList() ?? [];

  List<Map<String, dynamic>> getClasses() =>
      _user?.classes.map((c) => c.toJson()).toList() ?? [];

  List<Map<String, dynamic>> getCourses() =>
      _user?.courses.map((c) => c.toJson()).toList() ?? [];

  List<Map<String, dynamic>> getFormClasses() =>
      _user?.formClasses.map((fc) => fc.toJson()).toList() ?? [];

  List<Map<String, dynamic>> getStaffCourses() =>
      _user?.staffCourses.map((sc) => sc.toJson()).toList() ?? [];

  Map<String, dynamic> getUserProfile() {
    final userBox = Hive.box('userData');
    final userData = userBox.get('userData');
    if (userData == null) return {};
    final userDataMap = _deepConvertMap(userData);
    if (userDataMap == null) return {};
    final profileData = userDataMap['data']?['profile'];
    if (profileData is Map<String, dynamic>) return profileData;
    if (profileData is Map) return Map<String, dynamic>.from(profileData);
    return {};
  }

  /// Called automatically by ApiService when a 401 is received.
  /// Exchanges the stored refresh_token for a new access_token and persists both.
  /// Returns the new access_token, or null if the refresh fails (triggers logout).
  Future<String?> _doRefreshToken() async {
    try {
      final storedRefreshToken =
          await _secureStorage.read(key: 'refresh_token');
      if (storedRefreshToken == null) {
        await logout();
        return null;
      }

      final response = await _authService.refreshToken(storedRefreshToken);

      if (response.success && response.data != null) {
        final newAccessToken = response.data!['access_token']?.toString();
        final newRefreshToken = response.data!['refresh_token']?.toString();

        if (newAccessToken == null) {
          await logout();
          return null;
        }

        _accessToken = newAccessToken;
        await _secureStorage.write(key: 'access_token', value: newAccessToken);
        locator<ApiService>().setAuthToken(newAccessToken);

        if (newRefreshToken != null) {
          await _secureStorage.write(
              key: 'refresh_token', value: newRefreshToken);
        }

        notifyListeners();
        return newAccessToken;
      }

      if (response.statusCode >= 500 ||
          response.message.toLowerCase().contains('network')) {
        return null;
      }

      await logout();
      return null;
    } catch (e) {
      return null;
    }
  }
}
