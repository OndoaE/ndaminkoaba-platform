import { LessonStatus, Prisma, UserRole } from '@prisma/client';

/// "Published lessons only": learners and visitors see only lessons whose
/// status is PUBLISHED. Staff always see everything.
///
/// It is OFF unless the server is started with LESSONS_PUBLISHED_ONLY=true.
/// While it is off, nothing here changes any response. Before switching it on,
/// run `npm run lessons:preview`: with no published lessons, learners would see
/// no lessons at all.
///
/// It only affects what is read. No lesson, progress record or certificate is
/// changed. Course completion and certificates are still judged on every lesson
/// in the course, so a course that is partly published cannot be completed.

export function publishedOnlyEnabled(
  env: NodeJS.ProcessEnv = process.env,
): boolean {
  return env.LESSONS_PUBLISHED_ONLY === 'true';
}

/// Whether this requester is limited to published lessons.
export function limitedToPublished(
  user?: { role?: string } | null,
  env: NodeJS.ProcessEnv = process.env,
): boolean {
  if (!publishedOnlyEnabled(env)) return false;
  return user?.role !== UserRole.ADMIN && user?.role !== UserRole.TEACHER;
}

/// Condition on a lesson query. Empty when there is no limit.
export function lessonWhere(limited: boolean): Prisma.LessonWhereInput {
  return limited ? { status: LessonStatus.PUBLISHED } : {};
}

/// Condition that keeps only courses with at least one published lesson.
export function courseWhere(limited: boolean): Prisma.CourseWhereInput {
  return limited
    ? { modules: { some: { lessons: { some: lessonWhere(true) } } } }
    : {};
}

const LESSON_STATUSES = new Set<string>(Object.values(LessonStatus));

/// Marks something that must not be sent.
export const HIDDEN = Symbol('hidden');

type Json = Record<string, unknown>;

function isPlainObject(value: unknown): value is Json {
  if (value === null || typeof value !== 'object') return false;
  const proto = Object.getPrototypeOf(value);
  return proto === Object.prototype || proto === null;
}

/// A lesson row, as opposed to a course (which also has a status).
function isLesson(value: Json): boolean {
  return (
    typeof value.moduleId === 'string' &&
    typeof value.status === 'string' &&
    LESSON_STATUSES.has(value.status)
  );
}

/// Removes unpublished lessons wherever they appear in a response, including
/// when they are nested inside a course, bookmark or history entry:
///
/// * an unpublished lesson in a list is dropped;
/// * a record that exists only for a hidden lesson (a bookmark, a history entry,
///   a quiz) is dropped with it;
/// * a vocabulary word is kept, without the hidden lesson;
/// * a module left with no lessons is dropped, and its course is marked
///   `hasHiddenLessons` so the app does not offer a certificate yet.
///
/// Returns [HIDDEN] when the whole value must not be sent. The input is not
/// modified.
export function hideUnpublishedLessons(value: unknown): unknown {
  return walk(value, { hid: false });
}

function walk(value: unknown, seen: { hid: boolean }): unknown {
  if (Array.isArray(value)) {
    const result: unknown[] = [];
    for (const item of value) {
      const kept = walk(item, seen);
      if (kept !== HIDDEN) result.push(kept);
    }
    return result;
  }
  if (!isPlainObject(value)) return value;

  if (isLesson(value) && value.status !== LessonStatus.PUBLISHED) {
    seen.hid = true;
    return HIDDEN;
  }

  const within = { hid: false };
  const result: Json = {};
  for (const [key, child] of Object.entries(value)) {
    const kept = walk(child, within);
    if (kept !== HIDDEN) {
      result[key] = kept;
      continue;
    }
    if (key === 'lesson') {
      // A dictionary word stands on its own; other records do not.
      if (typeof value.word === 'string' && 'englishMeaning' in value) {
        result[key] = null;
        continue;
      }
      return HIDDEN;
    }
    if (key === 'quiz') return HIDDEN;
    result[key] = null;
  }
  if (within.hid) seen.hid = true;

  const emptiedModule =
    typeof value.courseId === 'string' &&
    Array.isArray(value.lessons) &&
    value.lessons.length > 0 &&
    (result.lessons as unknown[]).length === 0;
  if (emptiedModule) return HIDDEN;

  const isCourse = Array.isArray(value.modules) && typeof value.level === 'string';
  if (isCourse && within.hid) result.hasHiddenLessons = true;

  return result;
}
