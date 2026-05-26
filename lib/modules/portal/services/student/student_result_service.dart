import 'package:hive/hive.dart';
import 'package:linkschool/modules/portal/model/student/student_result_model.dart';
import 'package:linkschool/modules/services/api/api_service.dart';

class StudentResultService {
  final ApiService _apiService;
  StudentResultService(this._apiService);

  Future<StudentResultModel> getStudentResult({
    required int levelid,
    required int classid,
    required int term,
    required String year,
    String db = 'aalmgzmy_linkskoo_practice',
  }) async {
    final userBox = Hive.box('userData');
    final token = userBox.get('access_token');
    final dbName = userBox.get('_db');
    final studentId = userBox.get('student_id');
    if (token == null || dbName == null || studentId == null) {
      throw StateError("Student session cache is incomplete.");
    }

    _apiService.setAuthToken(token.toString());

    try {
      final response = await _apiService.get<Map<String, dynamic>>(
        endpoint: 'portal/students/$studentId/result/$term',
        queryParams: {
          '_db': dbName,
          'year': year,
          'term': term,
          'class_id': classid,
          'level_id': levelid
        },
      );

      if (response.statusCode == 200) {
        return StudentResultModel.fromJson(response.rawData!['response']);
      }

      throw Exception("Failed to Fetch Student Result: ${response.message}");
    } catch (e) {
      throw Exception("Failed to Fetch ma: $e");
    }
  }

// // Example method to delete a comment
// Future<void> deleteComment(String commentId) async {
//   // Implement the logic to delete a comment from the API or database
// }
}
