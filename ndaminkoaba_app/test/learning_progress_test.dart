import 'package:flutter_test/flutter_test.dart';
import 'package:ndaminkoaba_app/features/courses/domain/models/course.dart';
import 'package:ndaminkoaba_app/features/courses/domain/models/enrolled_course.dart';

EnrolledCourse enrolled(
  String id, {
  int progress = 0,
  String status = 'ACTIVE',
  int lessons = 10,
  int completed = 0,
  DateTime? last,
}) => EnrolledCourse(
  courseId: id,
  title: id,
  level: 'BEGINNER',
  lessons: lessons,
  progress: progress,
  completedLessons: completed,
  lastActivityAt: last,
  status: status,
);

Course course(String id, String level) => Course(
  id: id,
  title: id,
  description: '',
  level: level,
  image: '',
  lessons: 1,
);

void main() {
  group('EnrolledCourse.pickCurrent', () {
    test('prefers the studied course over a newer, untouched enrolment', () {
      final picked = EnrolledCourse.pickCurrent([
        enrolled('advanced'),
        enrolled('a1', progress: 6, last: DateTime(2026, 1, 1)),
      ]);
      expect(picked?.courseId, 'a1');
    });

    test('picks the most recently studied course', () {
      final picked = EnrolledCourse.pickCurrent([
        enrolled('old', progress: 80, last: DateTime(2026, 1, 1)),
        enrolled('recent', progress: 5, last: DateTime(2026, 2, 1)),
      ]);
      expect(picked?.courseId, 'recent');
    });

    test('without activity dates, picks the one furthest along', () {
      final picked = EnrolledCourse.pickCurrent([
        enrolled('untouched'),
        enrolled('started', progress: 25),
      ]);
      expect(picked?.courseId, 'started');
    });

    test('never offers a finished course', () {
      expect(
        EnrolledCourse.pickCurrent([
          enrolled('done', progress: 100),
          enrolled('closed', progress: 100, status: 'COMPLETED'),
        ]),
        isNull,
      );
    });

    test('next lesson number stays inside the course', () {
      expect(enrolled('a', lessons: 31, completed: 2).nextLessonNumber, 3);
      expect(enrolled('b', lessons: 3, completed: 3).nextLessonNumber, 3);
      expect(enrolled('c', lessons: 0).nextLessonNumber, 1);
    });
  });

  group('EnrolledCourse.fromJson', () {
    test('reads the live counts sent by the server', () {
      final result = EnrolledCourse.fromJson({
        'courseId': 'c1',
        'status': 'ACTIVE',
        'progress': 6,
        'completedLessons': 2,
        'totalLessons': 31,
        'lastActivityAt': '2026-01-05T10:00:00.000Z',
      });
      expect(result.completedLessons, 2);
      expect(result.lessons, 31);
      expect(result.lastActivityAt, DateTime.utc(2026, 1, 5, 10));
    });

    test('still works with an older server', () {
      final result = EnrolledCourse.fromJson({
        'courseId': 'c1',
        'status': 'ACTIVE',
        'progress': 50,
        'course': {
          'modules': [
            {
              'lessons': [{}, {}, {}, {}],
            },
          ],
        },
      });
      expect(result.lessons, 4);
      expect(result.completedLessons, 2);
      expect(result.lastActivityAt, isNull);
    });
  });

  group('Course.inLearningOrder', () {
    test('lists Beginner first and the oldest first within a level', () {
      final ordered = Course.inLearningOrder([
        course('advanced', 'ADVANCED'),
        course('beginner-new', 'BEGINNER'),
        course('intermediate', 'INTERMEDIATE'),
        course('beginner-old', 'BEGINNER'),
      ]);
      expect(ordered.map((c) => c.id), [
        'beginner-old',
        'beginner-new',
        'intermediate',
        'advanced',
      ]);
    });
  });
}
