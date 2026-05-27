import 'package:flutter/foundation.dart';
import 'package:linkschool/modules/services/api/api_service.dart';

class AuthService {
  final ApiService _apiService;

  AuthService(this._apiService);

  Future<ApiResponse<Map<String, dynamic>>> login(
      String username, String password, String schoolCode) async {
    final response = await _apiService.post<Map<String, dynamic>>(
      endpoint: 'portal/auth/login',
      body: {
        'username': username,
        'password': password,
        'school_code': int.parse(schoolCode),
      },
      addDatabaseParam: false,
      fromJson: _extractAuthPayload,
    );

    if (kDebugMode) {
      debugPrint(
        '[AuthService] login response: '
        'statusCode=${response.statusCode}, '
        'success=${response.success}, '
        'message=${response.message}, '
        'data=${response.data}, '
        'rawData=${response.rawData}',
      );
    }

    return response;
  }

  Future<ApiResponse<Map<String, dynamic>>> refreshToken(
      String refreshToken) async {
    return _apiService.post<Map<String, dynamic>>(
      endpoint: 'portal/auth/refresh',
      body: {'refresh_token': refreshToken},
      addDatabaseParam: false,
      fromJson: _extractAuthPayload,
    );
  }

  Map<String, dynamic> _extractAuthPayload(Map<String, dynamic> json) {
    final payload = json['response'] ?? json['data'] ?? json;
    return Map<String, dynamic>.from(payload as Map);
  }
}
