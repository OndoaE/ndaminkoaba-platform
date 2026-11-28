class EnrolledCourse {
  final String courseId;
  final String title;
  final String? frenchTitle;
  final String level;
  final int lessons;
  final int progress;
  final int completedLessons;
  final DateTime? lastActivityAt;
  final String status;

  const EnrolledCourse({
    required this.courseId,
    required this.title,
    this.frenchTitle,
    required this.level,
    required this.lessons,
    required this.progress,
    required this.status,
    this.completedLessons = 0,
    this.lastActivityAt,
  });

  /// The course to offer under "Continue learning": the unfinished course the
  /// learner studied most recently. Opening a course enrols the learner, so the
  /// newest enrolment is often one they have never studied. With no recorded
  /// activity, the one furthest along wins.
  static EnrolledCourse? pickCurrent(List<EnrolledCourse> enrollments) {
    final open = enrollments
        .where((e) => e.status == 'ACTIVE' && e.progress < 100)
        .toList();
    if (open.isEmpty) return null;

    return open.reduce((best, next) {
      final a = best.lastActivityAt;
      final b = next.lastActivityAt;
      if (a != null || b != null) {
        if (a == null) return next;
        if (b == null) return best;
        return b.isAfter(a) ? next : best;
      }
      return next.progress > best.progress ? next : best;
    });
  }

  /// The position of the next lesson to study, counted across the course.
  int get nextLessonNumber =>
      lessons == 0 ? 1 : (completedLessons + 1).clamp(1, lessons);

  factory EnrolledCourse.fromJson(Map<String, dynamic> json) {
    final course = json['course'] as Map<String, dynamic>? ?? {};
    final modules = course['modules'] as List? ?? [];

    int lessonCount = 0;
    for (final module in modules) {
      final lessons = (module as Map<String, dynamic>)['lessons'] as List?;
      lessonCount += lessons?.length ?? 0;
    }

    final progress = (json['progress'] as num?)?.toInt() ?? 0;
    // An older server does not send the lesson counts, so estimate them.
    final totalLessons =
        (json['totalLessons'] as num?)?.toInt() ?? lessonCount;

    return EnrolledCourse(
      courseId: course['id'] ?? json['courseId'] ?? '',
      title: course['title'] ?? '',
      frenchTitle: course['frenchTitle'],
      level: (course['level'] ?? '').toString(),
      lessons: totalLessons,
      progress: progress,
      completedLessons:
          (json['completedLessons'] as num?)?.toInt() ??
          (progress * totalLessons / 100).round(),
      lastActivityAt: DateTime.tryParse(
        json['lastActivityAt']?.toString() ?? '',
      ),
      status: (json['status'] ?? '').toString(),
    );
  }
}
