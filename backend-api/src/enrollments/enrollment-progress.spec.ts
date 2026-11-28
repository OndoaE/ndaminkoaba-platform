import { summariseEnrollment } from './enrollment-progress';

const course = (...ids: string[]) => ({
  modules: [{ lessons: ids.map((id) => ({ id })) }],
});

const at = (day: number) => new Date(Date.UTC(2026, 0, day));

describe('summariseEnrollment', () => {
  it('replaces a stale stored percentage with the live one', () => {
    // 2 of 8 lessons was 25%; the course has since grown to 31 lessons.
    const ids = Array.from({ length: 31 }, (_, i) => `l${i}`);
    const result = summariseEnrollment(
      { status: 'ACTIVE', progress: 25, course: course(...ids) },
      [
        { lessonId: 'l0', completed: true, updatedAt: at(1) },
        { lessonId: 'l1', completed: true, updatedAt: at(2) },
      ],
    );

    expect(result.progress).toBe(6);
    expect(result.completedLessons).toBe(2);
    expect(result.totalLessons).toBe(31);
  });

  it('ignores other courses and unfinished lessons', () => {
    const result = summariseEnrollment(
      { status: 'ACTIVE', progress: 0, course: course('a', 'b') },
      [
        { lessonId: 'a', completed: false, updatedAt: at(1) },
        { lessonId: 'elsewhere', completed: true, updatedAt: at(9) },
      ],
    );

    expect(result.progress).toBe(0);
    expect(result.completedLessons).toBe(0);
    expect(result.lastActivityAt).toEqual(at(1));
  });

  it('counts a lesson view as activity but not as completion', () => {
    const result = summariseEnrollment(
      { status: 'ACTIVE', progress: 0, course: course('a', 'b') },
      [{ lessonId: 'a', completed: true, updatedAt: at(1) }],
      [{ lessonId: 'b', updatedAt: at(5) }],
    );

    expect(result.completedLessons).toBe(1);
    expect(result.lastActivityAt).toEqual(at(5));
  });

  it('keeps a finished course at 100% after lessons are added', () => {
    const result = summariseEnrollment(
      { status: 'COMPLETED', progress: 100, course: course('a', 'b') },
      [{ lessonId: 'a', completed: true, updatedAt: at(1) }],
    );

    expect(result.progress).toBe(100);
  });

  it('returns zero and no activity for an empty, untouched course', () => {
    const result = summariseEnrollment(
      { status: 'ACTIVE', progress: 40, course: { modules: [] } },
      [],
    );

    expect(result).toEqual({
      progress: 0,
      completedLessons: 0,
      totalLessons: 0,
      lastActivityAt: null,
    });
  });
});
