class Course {
  const Course({
    required this.id,
    required this.title,
    required this.filiere,
    required this.group,
    required this.room,
    required this.start,
    required this.end,
    this.teacher,
  });

  final int id;
  final String title;
  final String filiere;
  final String group;
  final String room;
  final DateTime start;
  final DateTime end;
  final String? teacher;

  Course copyWith({
    String? title,
    String? filiere,
    String? group,
    String? room,
    DateTime? start,
    DateTime? end,
    String? teacher,
  }) {
    return Course(
      id: id,
      title: title ?? this.title,
      filiere: filiere ?? this.filiere,
      group: group ?? this.group,
      room: room ?? this.room,
      start: start ?? this.start,
      end: end ?? this.end,
      teacher: teacher ?? this.teacher,
    );
  }
}
