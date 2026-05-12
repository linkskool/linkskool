import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:linkschool/modules/auth/model/user.dart';
import 'package:linkschool/modules/auth/service/auth_service.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';
import 'package:linkschool/modules/services/api/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum SilentLoginResult {
  success,
  invalidCredentials,
  networkError,
  unknownError,
}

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
  bool _isDemoLogin = false;
  LoginSource _loginSource = LoginSource.none;
  Map<String, dynamic>? _settings;

  bool _isSilentLoginInProgress = false;

  User? get user => _user;
  String? get token => _accessToken;
  bool get isLoggedIn => _isLoggedIn;
  bool get isDemoLogin => _isDemoLogin;
  LoginSource get loginSource => _loginSource;
  Map<String, dynamic>? get settings => _settings;
  bool get isSilentLoginInProgress => _isSilentLoginInProgress;

  /// Main login method - saves credentials for future silent login
  Future<void> login(String username, String password, String schoolCode,
      {bool isDemoLogin = false}) async {
    try {
      final response = await _authService.login(username, password, schoolCode);
      if (response.success && response.data != null) {
        await _saveLoginCredentials(
          username,
          password,
          schoolCode,
          isDemoLogin: isDemoLogin,
        );

        await _processLoginResponse(
          response.data!,
          isDemoLogin: isDemoLogin,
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

  Future<void> _saveLoginCredentials(
      String username, String password, String schoolCode,
      {required bool isDemoLogin}) async {
    try {
      await _secureStorage.write(key: 'saved_username', value: username);
      await _secureStorage.write(key: 'saved_password', value: password);
      await _secureStorage.write(key: 'saved_school_code', value: schoolCode);

      final userBox = Hive.box('userData');
      await userBox.put('has_saved_credentials', true);
      await userBox.put('isDemoLogin', isDemoLogin);
    } catch (e) {
      // Intentionally ignored.
    }
  }

  Future<void> _processLoginResponse(
    Map<String, dynamic> responseData, {
    required bool isDemoLogin,
    required LoginSource loginSource,
  }) async {
    final userBox = Hive.box('userData');
    final convertedData = _deepConvertMap(responseData)!;

    await userBox.put('userData', convertedData);

    final userData = convertedData['data'] as Map<String, dynamic>;
    _user = User.fromJson(userData);
    _accessToken = convertedData['access_token']?.toString();
    _isLoggedIn = true;
    _isDemoLogin = isDemoLogin;
    _loginSource = loginSource;

    final rawRefreshToken = convertedData['refresh_token']?.toString();
    if (rawRefreshToken != null) {
      await _secureStorage.write(key: 'refresh_token', value: rawRefreshToken);
    }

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
    await userBox.put('access_token', _accessToken);
    await userBox.put('sessionValid', true);
    await userBox.put('lastLoginTime', DateTime.now().millisecondsSinceEpoch);
    await userBox.put('isDemoLogin', _isDemoLogin);

    final apiService = locator<ApiService>();
    apiService.setAuthToken(_accessToken!);
    apiService.setTokenRefresher(_doRefreshToken);

    await _saveRoleSpecificData(userData, userBox);
  }

  /// Save role-specific data based on user type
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
      await userBox.put('student_profile', profile);

      await userBox.put('student_id',
          profile['id']?.toString() ?? profile['staff_id']?.toString());
      await userBox.put('class_id', profile['class_id']?.toString());
      await userBox.put('level_id', profile['level_id']?.toString());
      await userBox.put('registration_no', profile['registration_no']);

      if (_settings != null && _settings!.containsKey('year')) {
        await userBox.put('current_year', _settings!['year'].toString());
      }
    }
  }

  Future<void> checkLoginStatus() async {
    try {
      // Check if we have saved credentials in secure storage
      final savedUsername = await _secureStorage.read(key: 'saved_username');
      final savedPassword = await _secureStorage.read(key: 'saved_password');
      final savedSchoolCode =
          await _secureStorage.read(key: 'saved_school_code');
      final hasSecureCredentials = savedUsername != null &&
          savedPassword != null &&
          savedSchoolCode != null;

      // If we have saved credentials, always attempt a fresh login
      if (hasSecureCredentials) {
        final result = await _attemptSilentLogin();

        if (result == SilentLoginResult.success) {
          return;
        } else if (result == SilentLoginResult.networkError) {
          await _restoreFromSavedSession();
          return;
        } else {
          // Clear invalid credentials
          await _clearSavedCredentials();
        }
      }

      // No valid credentials - user needs to log in manually
      _isLoggedIn = false;
      _user = null;
      _accessToken = null;
      _isDemoLogin = false;
      _loginSource = LoginSource.none;
      _settings = null;
      notifyListeners();
    } catch (e) {
      await _clearCorruptedSession();
    }
  }

  Future<SilentLoginResult> _attemptSilentLogin() async {
    try {
      _isSilentLoginInProgress = true;
      notifyListeners();

      final username = await _secureStorage.read(key: 'saved_username');
      final password = await _secureStorage.read(key: 'saved_password');
      final schoolCode = await _secureStorage.read(key: 'saved_school_code');
      final isDemoLogin =
          Hive.box('userData').get('isDemoLogin', defaultValue: false) == true;

      if (username == null || password == null || schoolCode == null) {
        return SilentLoginResult.invalidCredentials;
      }

      final response = await _authService.login(username, password, schoolCode);

      if (response.success && response.data != null) {
        await _processLoginResponse(
          response.data!,
          isDemoLogin: isDemoLogin,
          loginSource: LoginSource.silent,
        );

        _isSilentLoginInProgress = false;
        notifyListeners();

        return SilentLoginResult.success;
      } else {
        final message = response.message.toLowerCase();
        if (message.contains('network') ||
            message.contains('socketexception') ||
            message.contains('failed host lookup')) {
          return SilentLoginResult.networkError;
        }
        return SilentLoginResult.invalidCredentials;
      }
    } catch (e) {
      final message = e.toString().toLowerCase();
      if (message.contains('network') ||
          message.contains('socketexception') ||
          message.contains('failed host lookup')) {
        return SilentLoginResult.networkError;
      }
      return SilentLoginResult.unknownError;
    } finally {
      _isSilentLoginInProgress = false;
    }
  }

  Future<void> _restoreFromSavedSession() async {
    final userBox = Hive.box('userData');

    final isLoggedIn = userBox.get('isLoggedIn', defaultValue: false) == true;
    final sessionValid =
        userBox.get('sessionValid', defaultValue: false) == true;
    final userData = userBox.get('userData');
    // Support both old 'token' key and new 'access_token' key
    final token = userBox.get('access_token') ?? userBox.get('token');
    final isDemoLogin = userBox.get('isDemoLogin', defaultValue: false) == true;

    if (isLoggedIn && sessionValid && userData != null && token != null) {
      final userDataMap = _deepConvertMap(userData);

      if (userDataMap == null || !userDataMap.containsKey('data')) {
        await _clearCorruptedSession();
        return;
      }

      final userDataContent = userDataMap['data'];
      if (userDataContent == null || userDataContent is! Map<String, dynamic>) {
        await _clearCorruptedSession();
        return;
      }

      try {
        _user = User.fromJson(userDataContent);
        _accessToken = token.toString();

        _isLoggedIn = true;
        _isDemoLogin = isDemoLogin;
        _loginSource = LoginSource.silent;

        final apiService = locator<ApiService>();
        apiService.setAuthToken(_accessToken!);
        apiService.setTokenRefresher(_doRefreshToken);

        final settings = userBox.get('settings');
        if (settings != null) {
          _settings = _deepConvertMap(settings);
        }

        await userBox.put(
            'lastLoginTime', DateTime.now().millisecondsSinceEpoch);
        notifyListeners();
      } catch (e) {
        await _clearCorruptedSession();
      }
    } else {
      _isLoggedIn = false;
      _user = null;
      _accessToken = null;
      _isDemoLogin = false;
      _loginSource = LoginSource.none;
      _settings = null;
      notifyListeners();
    }
  }

  Future<void> _clearSavedCredentials() async {
    try {
      await _secureStorage.delete(key: 'saved_username');
      await _secureStorage.delete(key: 'saved_password');
      await _secureStorage.delete(key: 'saved_school_code');
      await _secureStorage.delete(key: 'refresh_token');

      final userBox = Hive.box('userData');
      await userBox.delete('has_saved_credentials');
      await userBox.delete('isDemoLogin');
    } catch (e) {
      // Intentionally ignored.
    }
  }

  Future<void> logout() async {
    try {
      await _clearSavedCredentials();

      final userBox = Hive.box('userData');
      await userBox.clear();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      final apiService = locator<ApiService>();
      apiService.setAuthToken('');

      _user = null;
      _accessToken = null;
      _isLoggedIn = false;
      _isDemoLogin = false;
      _loginSource = LoginSource.none;
      _settings = null;

      notifyListeners();
    } catch (e) {
      _user = null;
      _accessToken = null;
      _isLoggedIn = false;
      _isDemoLogin = false;
      _loginSource = LoginSource.none;
      _settings = null;
      notifyListeners();
    }
  }

  /// Deep convert map helper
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
      final userBox = Hive.box('userData');
      await userBox.clear();

      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      _user = null;
      _accessToken = null;
      _isLoggedIn = false;
      _isDemoLogin = false;
      _loginSource = LoginSource.none;
      _settings = null;

      notifyListeners();
    } catch (e) {
      // Intentionally ignored.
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

        final userBox = Hive.box('userData');
        await userBox.put('access_token', newAccessToken);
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
