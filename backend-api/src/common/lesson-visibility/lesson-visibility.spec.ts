import {
  courseWhere,
  HIDDEN,
  hideUnpublishedLessons,
  lessonWhere,
  limitedToPublished,
  publishedOnlyEnabled,
} from './lesson-visibility';

const on = { LESSONS_PUBLISHED_ONLY: 'true' } as NodeJS.ProcessEnv;

const lesson = (id: string, status: string) => ({
  id,
  moduleId: 'm1',
  status,
});

describe('published lessons only: the switch', () => {
  it('is off unless set to exactly "true"', () => {
    for (const value of [undefined, '', 'false', '1', 'TRUE', 'yes']) {
      const env = { LESSONS_PUBLISHED_ONLY: value } as NodeJS.ProcessEnv;
      expect(publishedOnlyEnabled(env)).toBe(false);
      expect(limitedToPublished({ role: 'LEARNER' }, env)).toBe(false);
      expect(limitedToPublished(undefined, env)).toBe(false);
    }
    expect(publishedOnlyEnabled(on)).toBe(true);
  });

  it('limits learners and visitors, never staff', () => {
    expect(limitedToPublished(undefined, on)).toBe(true);
    expect(limitedToPublished({ role: 'LEARNER' }, on)).toBe(true);
    expect(limitedToPublished({ role: 'ADMIN' }, on)).toBe(false);
    expect(limitedToPublished({ role: 'TEACHER' }, on)).toBe(false);
  });

  it('adds no query condition when not limited', () => {
    expect(lessonWhere(false)).toEqual({});
    expect(courseWhere(false)).toEqual({});
    expect(lessonWhere(true)).toEqual({ status: 'PUBLISHED' });
  });
});

describe('hideUnpublishedLessons', () => {
  it('drops every status except PUBLISHED from a list', () => {
    const items = ['DRAFT', 'IN_REVIEW', 'APPROVED', 'PUBLISHED'].map((s) =>
      lesson(s, s),
    );
    expect(hideUnpublishedLessons({ items })).toEqual({
      items: [lesson('PUBLISHED', 'PUBLISHED')],
    });
  });

  it('hides a single unpublished lesson altogether', () => {
    expect(hideUnpublishedLessons(lesson('a', 'DRAFT'))).toBe(HIDDEN);
  });

  it('does not mistake a draft course for a lesson', () => {
    const course = { id: 'c', level: 'BEGINNER', status: 'DRAFT', modules: [] };
    expect(hideUnpublishedLessons(course)).toEqual(course);
  });

  it('drops emptied modules and marks the course as unfinished', () => {
    const result = hideUnpublishedLessons({
      id: 'c',
      level: 'BEGINNER',
      modules: [
        { id: 'm1', courseId: 'c', lessons: [lesson('a', 'PUBLISHED')] },
        { id: 'm2', courseId: 'c', lessons: [lesson('b', 'DRAFT')] },
      ],
    });
    expect(result).toEqual({
      id: 'c',
      level: 'BEGINNER',
      modules: [{ id: 'm1', courseId: 'c', lessons: [lesson('a', 'PUBLISHED')] }],
      hasHiddenLessons: true,
    });
  });

  it('does not mark a fully published course', () => {
    const course = {
      id: 'c',
      level: 'BEGINNER',
      modules: [
        { id: 'm1', courseId: 'c', lessons: [lesson('a', 'PUBLISHED')] },
        { id: 'm2', courseId: 'c', lessons: [] },
      ],
    };
    expect(hideUnpublishedLessons(course)).toEqual(course);
  });

  it('drops bookmarks, history and quizzes of a hidden lesson', () => {
    const items = [
      { id: 'b1', lessonId: 'a', lesson: lesson('a', 'DRAFT') },
      { id: 'b2', lessonId: 'p', lesson: lesson('p', 'PUBLISHED') },
      { id: 'attempt', quiz: { id: 'q', lesson: lesson('a', 'DRAFT') } },
    ];
    expect(hideUnpublishedLessons(items)).toEqual([items[1]]);
  });

  it('keeps a dictionary word but not its hidden lesson', () => {
    const word = {
      word: 'x',
      englishMeaning: 'y',
      lesson: lesson('a', 'DRAFT'),
    };
    expect(hideUnpublishedLessons([word])).toEqual([
      { word: 'x', englishMeaning: 'y', lesson: null },
    ]);
  });

  it('leaves dates and other values untouched and does not edit its input', () => {
    const input = {
      at: new Date(0),
      count: 0,
      text: null,
      items: [lesson('a', 'DRAFT')],
    };
    const result = hideUnpublishedLessons(input) as typeof input;
    expect(result.at).toBe(input.at);
    expect(result.count).toBe(0);
    expect(result.text).toBeNull();
    expect(input.items).toHaveLength(1);
  });
});
