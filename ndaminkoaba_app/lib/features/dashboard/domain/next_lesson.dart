import '../../courses/domain/models/course_detail.dart';

/// The first lesson a learner has not finished, in the same order the course
/// screen uses (which is also the order lessons unlock in).
class NextLesson {
  const NextLesson({
    required this.lesson,
    required this.module,
    required this.number,
    required this.totalLessons,
    required this.moduleSteps,
  });

  final CourseDetailLesson lesson;
  final CourseDetailModule module;

  /// Position across the whole course, starting at 1.
  final int number;
  final int totalLessons;

  /// One entry per lesson in [module], in order: true when completed.
  final List<bool> moduleSteps;

  static NextLesson? find(CourseDetail course, Set<String> completedIds) {
    final modules = [...course.modules]
      ..sort((a, b) => a.orderNumber.compareTo(b.orderNumber));
    final lessonsOf = {
      for (final module in modules)
        module: [...module.lessons]
          ..sort((a, b) => a.orderNumber.compareTo(b.orderNumber)),
    };
    final total = lessonsOf.values.fold<int>(0, (sum, l) => sum + l.length);

    var number = 0;
    for (final module in modules) {
      for (final lesson in lessonsOf[module]!) {
        number++;
        if (completedIds.contains(lesson.id)) continue;
        return NextLesson(
          lesson: lesson,
          module: module,
          number: number,
          totalLessons: total,
          moduleSteps: [
            for (final item in lessonsOf[module]!)
              completedIds.contains(item.id),
          ],
        );
      }
    }
    return null;
  }
}
