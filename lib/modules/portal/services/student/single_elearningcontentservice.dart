import 'package:hive/hive.dart';
import 'package:linkschool/modules/portal/model/student/single_elearningcontentmodel.dart';
import 'package:linkschool/modules/services/api/api_service.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

class SingleElearningcontentservice {
  final ApiService _apiService = locator<ApiService>();

  Future<SingleElearningContentData> getElearningContentData(
      int contentid) async {
    try {
      final userBox = Hive.box('userData');
      final token = userBox.get('access_token');
      final dbName = userBox.get('_db');

      if (token == null || dbName == null) {
        throw StateError("Student session cache is incomplete.");
      }

      _apiService.setAuthToken(token.toString());
      final response = await _apiService.get(
        endpoint: 'portal/elearning/contents/$contentid',
        queryParams: {
          '_db': dbName,
          //add student id and syllabus id
        },
      );
      final data = response;

      return SingleElearningContentData.fromJson(data.rawData?['response']);
    } catch (e) {
      // You can log this or use a crash reporting service like Sentry
      throw Exception('Failed to fetch dashboard data: $e');
    }
  }
}
