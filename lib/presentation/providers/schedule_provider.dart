import 'package:flutter/foundation.dart';

import '../../data/course_repository.dart';
import '../../models/course.dart';
import '../../services/notification_service.dart';

class ScheduleProvider extends ChangeNotifier {
  ScheduleProvider({
    required CourseRepository repository,
    required NotificationService notifications,
  })  : _repository = repository,
        _notifications = notifications;

  final CourseRepository _repository;
  final NotificationService _notifications;

  List<Course> _courses = [];
  bool _isLoading = false;
  String? _error;

  List<Course> get courses => List.unmodifiable(_courses);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadCourses() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _courses = await _repository.getCourses();
      _courses.sort((a, b) => a.start.compareTo(b.start));
    } catch (e) {
      _error = 'Impossible de charger les cours : $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<Course> coursesForDay(DateTime day) {
    return _courses.where((course) =>
      course.start.year == day.year &&
      course.start.month == day.month &&
      course.start.day == day.day
    ).toList()..sort((a, b) => a.start.compareTo(b.start));
  }

  List<Course> filterCourses({
    String? filiere,
    String? group,
    DateTime? day,
  }) {
    return _courses.where((course) {
      final matchesFiliere = filiere == null ||
          filiere.isEmpty ||
          course.filiere.toLowerCase() == filiere.toLowerCase();
      final matchesGroup = group == null ||
          group.isEmpty ||
          course.group.toLowerCase() == group.toLowerCase();
      final matchesDay = day == null ||
          (course.start.year == day.year &&
           course.start.month == day.month &&
           course.start.day == day.day);
      return matchesFiliere && matchesGroup && matchesDay;
    }).toList()..sort((a, b) => a.start.compareTo(b.start));
  }

  /// Two courses conflict when they overlap in time for the same group.
  List<(Course, Course)> findTimeConflicts({String? filiere, String? group}) {
    final selected = filterCourses(filiere: filiere, group: group);
    final conflicts = <(Course, Course)>[];

    for (var i = 0; i < selected.length; i++) {
      for (var j = i + 1; j < selected.length; j++) {
        final first = selected[i];
        final second = selected[j];

        final sameGroup = first.filiere == second.filiere &&
            first.group == second.group;
        final overlaps = first.start.isBefore(second.end) &&
            second.start.isBefore(first.end);

        if (sameGroup && overlaps) {
          conflicts.add((first, second));
        }
      }
    }
    return conflicts;
  }

  Future<void> changeRoom({
    required int courseId,
    required String newRoom,
  }) async {
    final index = _courses.indexWhere((course) => course.id == courseId);
    if (index == -1) {
      throw ArgumentError.value(courseId, 'courseId', 'Cours introuvable');
    }

    final oldCourse = _courses[index];
    final normalizedRoom = newRoom.trim();
    if (normalizedRoom.isEmpty || normalizedRoom == oldCourse.room) return;

    await _repository.updateCourseRoom(
      courseId: courseId,
      newRoom: normalizedRoom,
    );

    _courses[index] = oldCourse.copyWith(room: normalizedRoom);
    notifyListeners();

    await _notifications.showRoomChanged(
      notificationId: courseId,
      courseTitle: oldCourse.title,
      oldRoom: oldCourse.room,
      newRoom: normalizedRoom,
    );
  }
}
