import 'package:flutter_test/flutter_test.dart';
import 'package:ndaminkoaba_app/features/courses/domain/models/course_detail.dart';

void main() {
  CourseDetail parse(Map<String, dynamic> extra) =>
      CourseDetail.fromJson({'id': 'c', 'level': 'BEGINNER', ...extra});

  test('a course is complete-able unless the server says lessons are hidden', () {
    expect(parse({}).hasHiddenLessons, isFalse);
    expect(parse({'hasHiddenLessons': false}).hasHiddenLessons, isFalse);
    expect(parse({'hasHiddenLessons': true}).hasHiddenLessons, isTrue);
  });
}
