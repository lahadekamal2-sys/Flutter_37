import '../models/course.dart';

/// Abdes should implement this contract using his sqflite database.
///
/// Keep database table/column names inside the concrete implementation,
/// not inside the provider or UI.
abstract interface class CourseRepository {
  Future<List<Course>> getCourses();

  Future<void> updateCourseRoom({
    required int courseId,
    required String newRoom,
  });
}
