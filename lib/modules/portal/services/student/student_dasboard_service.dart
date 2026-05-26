import 'package:hive/hive.dart';
import 'package:linkschool/modules/portal/model/student/dashboard_model.dart';
import 'package:linkschool/modules/services/api/api_service.dart';

class DashboardService {
  final ApiService _apiService;
  DashboardService(this._apiService);

  Future<DashboardData> getDashboardData(
      String classId, String levelId, String term) async {
    try {
      final userBox = Hive.box('userData');
      final token = userBox.get('access_token');
      final dbName = userBox.get('_db');
      final studentId = userBox.get('student_id');
      final academicYear = userBox.get('current_year');
      final academicTerm = userBox.get('current_term');

      if (token == null ||
          dbName == null ||
          studentId == null ||
          academicYear == null ||
          academicTerm == null) {
        throw StateError('Student session cache is incomplete.');
      }

      _apiService.setAuthToken(token.toString());
      final response = await _apiService.get(
        endpoint: 'portal/students/$studentId/elearning/dashboard',
        queryParams: {
          '_db': dbName,
          'class_id': classId,
          'level_id': levelId,
          'year': academicYear,
          'term': academicTerm,
        },
      );

      final data = response;

      // Parse the dashboard data
      final dashboardData = DashboardData.fromJson(data.rawData?['data']);

      // Store syllabus ID if available from recent quizzes
      int? syllabusid = userBox.get('syllabusid');
      if (syllabusid == null && dashboardData.recentQuizzes.isNotEmpty) {
        syllabusid = dashboardData.recentQuizzes[0].syllabusId;
        if (syllabusid != null) {
          await userBox.put('syllabusid', syllabusid);
        }
      }

      return dashboardData;
    } catch (e) {
      // You can log this or use a crash reporting service like Sentry
      throw Exception('Failed to fetch dashboard data: $e');
    }
  }
}
//
