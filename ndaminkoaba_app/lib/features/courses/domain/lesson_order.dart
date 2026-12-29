import 'models/course_detail.dart';

/// Every lesson of a course in the order a learner takes them: by module, then
/// by lesson, as one continuous chain.
List<CourseDetailLesson> lessonsInCourseOrder(CourseDetail course) {
  final modules = [...course.modules]
    ..sort((a, b) => a.orderNumber.compareTo(b.orderNumber));
  return modules.expand((module) => lessonsInModuleOrder(module)).toList();
}

List<CourseDetailLesson> lessonsInModuleOrder(CourseDetailModule module) =>
    [...module.lessons]..sort((a, b) => a.orderNumber.compareTo(b.orderNumber));

/// A lesson is locked until the one immediately before it in course order is
/// finished. The course page and the lesson outline both use this, so they can
/// never disagree.
Set<String> lockedLessonIds(CourseDetail course, Set<String> completed) {
  final ordered = lessonsInCourseOrder(course);
  return {
    for (var i = 1; i < ordered.length; i++)
      if (!completed.contains(ordered[i - 1].id)) ordered[i].id,
  };
}
