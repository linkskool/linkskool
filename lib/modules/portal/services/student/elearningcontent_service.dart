import 'package:hive/hive.dart';
import 'package:linkschool/modules/portal/model/student/elearningcontent_model.dart';
import 'package:linkschool/modules/services/api/api_service.dart';
import 'package:linkschool/modules/services/api/service_locator.dart';

class ElearningContentService {
  final ApiService _apiService = locator<ApiService>();

  Future<List<ElearningContentData>> getElearningContentData(
      int syllabusid) async {
    try {
      final userBox = Hive.box('userData');
      final token = userBox.get('access_token');
      final cachedSyllabusId = userBox.get('syllabusid');
      final dbName = userBox.get('_db');

      if (token == null || dbName == null) {
        throw StateError("Student session cache is incomplete.");
      }

      _apiService.setAuthToken(token.toString());
      final response = await _apiService.get(
        endpoint:
            'portal/elearning/syllabus/${cachedSyllabusId ?? syllabusid}/contents',
        queryParams: {
          '_db': dbName,
          //add student id and syllabus id
        },
      );

      final data = response;

      final contentList = (data.rawData?['response'] as List<dynamic>?)
              ?.map((e) => ElearningContentData.fromJson(e))
              .toList() ??
          [];
      return contentList;
    } catch (e) {
      // You can log this or use a crash reporting service like Sentry
      throw Exception('Failed to fetch dashboard data: $e');
    }
  }
}
