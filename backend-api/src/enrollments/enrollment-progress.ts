/// Works out an enrolment's progress from the learner's lesson records.
///
/// `Enrollment.progress` is a stored copy that is only refreshed when one of
/// that learner's progress records changes. When lessons are added to or
/// removed from a course, the copy goes stale and disagrees with the course
/// screen, which counts lessons live. Reads therefore compute the figure here
/// so that every screen shows the same number.

export type LessonActivity = {
  lessonId: string;
  updatedAt: Date;
  completed?: boolean;
};

export type EnrollmentForProgress = {
  status: string;
  progress: number;
  course: { modules: { lessons: { id: string }[] }[] };
};

export type EnrollmentSummary = {
  progress: number;
  completedLessons: number;
  totalLessons: number;
  lastActivityAt: Date | null;
};

/// `progressRecords` and `views` belong to the enrolment's own learner. They
/// may include lessons from other courses, which are ignored.
export function summariseEnrollment(
  enrollment: EnrollmentForProgress,
  progressRecords: readonly LessonActivity[],
  views: readonly LessonActivity[] = [],
): EnrollmentSummary {
  const lessonIds = new Set(
    enrollment.course.modules.flatMap((module) =>
      module.lessons.map((lesson) => lesson.id),
    ),
  );

  const completed = new Set<string>();
  let lastActivityAt: Date | null = null;

  for (const record of [...progressRecords, ...views]) {
    if (!lessonIds.has(record.lessonId)) continue;
    if (record.completed) completed.add(record.lessonId);
    if (!lastActivityAt || record.updatedAt > lastActivityAt) {
      lastActivityAt = record.updatedAt;
    }
  }

  const totalLessons = lessonIds.size;
  const liveProgress =
    totalLessons === 0 ? 0 : Math.round((completed.size / totalLessons) * 100);

  return {
    // A course the learner has already finished stays finished, even if
    // lessons are added to it later.
    progress: enrollment.status === 'COMPLETED' ? 100 : liveProgress,
    completedLessons: completed.size,
    totalLessons,
    lastActivityAt,
  };
}
