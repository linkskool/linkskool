import 'package:linkschool/modules/services/api/api_service.dart';

class AuthService {
  final ApiService _apiService;

  AuthService(this._apiService);

  Future<ApiResponse<Map<String, dynamic>>> login(
      String username, String password, String schoolCode) async {
    return _apiService.post<Map<String, dynamic>>(
      endpoint: 'portal/auth/login',
      body: {
        'username': username,
        'password': password,
        'school_code': int.parse(schoolCode),
      },
      addDatabaseParam: false,
      fromJson: (json) =>
          Map<String, dynamic>.from((json['response'] as Map?) ?? {}),
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> refreshToken(
      String refreshToken) async {
    return _apiService.post<Map<String, dynamic>>(
      endpoint: 'portal/auth/refresh',
      body: {'refresh_token': refreshToken},
      addDatabaseParam: false,
      fromJson: (json) =>
          Map<String, dynamic>.from((json['response'] as Map?) ?? {}),
    );
  }
}
