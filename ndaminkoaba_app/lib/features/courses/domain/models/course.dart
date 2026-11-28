class Course {
  final String id;
  final String title;
  final String description;
  final String? frenchTitle;
  final String? frenchDescription;
  final String level;
  final String image;
  final int lessons;
  final String languageId;

  const Course({
    required this.id,
    required this.title,
    required this.description,
    this.frenchTitle,
    this.frenchDescription,
    required this.level,
    required this.image,
    required this.lessons,
    this.languageId = '',
  });

  factory Course.fromJson(Map<String, dynamic> json) {
    final modules = json['modules'] as List? ?? [];

    int lessonCount = 0;

    for (final module in modules) {
      final lessons = module['lessons'] as List?;
      lessonCount += lessons?.length ?? 0;
    }

    return Course(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      frenchTitle: json['frenchTitle'],
      frenchDescription: json['frenchDescription'],
      level: (json['level'] ?? '').toString(),
      image: json['thumbnailUrl'] ?? '',
      lessons: lessonCount,
      languageId: json['languageId'] ?? '',
    );
  }

  /// Courses in the order a learner should meet them: Beginner first, and
  /// within a level the course created first. Takes the API's order, which is
  /// newest first and would otherwise put locked Advanced courses on top.
  static List<Course> inLearningOrder(List<Course> newestFirst) {
    const levels = ['BEGINNER', 'INTERMEDIATE', 'ADVANCED'];
    int rank(Course course) {
      final index = levels.indexOf(course.level);
      return index < 0 ? levels.length : index;
    }

    final oldestFirst = newestFirst.reversed.toList();
    return [
      for (var level = 0; level <= levels.length; level++)
        ...oldestFirst.where((course) => rank(course) == level),
    ];
  }
}
