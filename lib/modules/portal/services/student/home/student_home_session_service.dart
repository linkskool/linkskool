import 'package:hive/hive.dart';
import 'package:linkschool/modules/portal/model/student/student_home_session.dart';

class StudentHomeSessionService {
  StudentHomeSession getSession() {
    final userBox = Hive.box('userData');

    return StudentHomeSession(
      studentId: _readInt(userBox, 'student_id'),
      studentName: _readString(userBox, 'student_name'),
      classId: _readString(userBox, 'class_id'),
      levelId: _readString(userBox, 'level_id'),
      className: _readString(userBox, 'class_name'),
      academicYear: _readInt(userBox, 'current_year'),
      academicTerm: _readInt(userBox, 'current_term'),
    );
  }

  bool hasTakenQuiz(int quizId) {
    final userBox = Hive.box('userData');
    final quizzesTaken = userBox.get('quizzes', defaultValue: <dynamic>[]);
    return quizzesTaken is List && quizzesTaken.contains(quizId);
  }

  bool hasSubmittedAssignment(int assignmentId) {
    final userBox = Hive.box('userData');
    final assignmentsSubmitted =
        userBox.get('assignments', defaultValue: <dynamic>[]);
    return assignmentsSubmitted is List &&
        assignmentsSubmitted.contains(assignmentId);
  }

  String _readString(Box userBox, String key) {
    final value = userBox.get(key);
    if (value == null || value.toString().isEmpty) {
      throw StateError('Missing cached student session value: $key');
    }
    return value.toString();
  }

  int _readInt(Box userBox, String key) {
    final value = _readString(userBox, key);
    final parsed = int.tryParse(value);
    if (parsed == null) {
      throw StateError('Invalid cached student session value: $key=$value');
    }
    return parsed;
  }
}
