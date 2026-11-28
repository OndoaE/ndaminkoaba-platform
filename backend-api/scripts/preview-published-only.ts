/**
 * Shows what learners would see if "published lessons only" were switched on
 * (LESSONS_PUBLISHED_ONLY=true). It only reads public data: no sign-in, and
 * nothing is changed.
 *
 * Run it while the setting is still OFF, otherwise the server already hides the
 * drafts and every course looks complete.
 *
 *   npm run lessons:preview                         # the live API
 *   npm run lessons:preview -- --base http://localhost:3000/api
 */
const args = process.argv.slice(2);
const baseIndex = args.indexOf('--base');
const BASE = (
  baseIndex >= 0 && args[baseIndex + 1]
    ? args[baseIndex + 1]
    : 'https://api.ndaminkoaba.com/api'
).replace(/\/$/, '');

async function list(path: string): Promise<any[]> {
  const res = await fetch(BASE + path);
  if (!res.ok) throw new Error(`GET ${path} -> ${res.status}`);
  const json: any = await res.json();
  return (json.data ?? json).items;
}

async function main() {
  const [courses, lessons, modules] = await Promise.all([
    list('/courses?limit=1000'),
    list('/lessons?limit=1000'),
    list('/course-modules?limit=1000'),
  ]);
  const courseOfModule = new Map(modules.map((m) => [m.id, m.courseId]));

  console.log(`Source: ${BASE}\n`);
  console.log('Published / all lessons, by course:');
  let visibleCourses = 0;
  for (const course of courses) {
    const own = lessons.filter((l) => courseOfModule.get(l.moduleId) === course.id);
    const published = own.filter((l) => l.status === 'PUBLISHED').length;
    if (published > 0) visibleCourses++;
    const note =
      published === 0
        ? 'hidden from learners'
        : published < own.length
          ? 'shown; no certificate until every lesson is published'
          : 'shown in full';
    console.log(`  ${String(published).padStart(3)} / ${String(own.length).padEnd(3)} ${course.title}  (${note})`);
  }

  const published = lessons.filter((l) => l.status === 'PUBLISHED').length;
  console.log(`\nIf switched on now, learners would see ${published} of ${lessons.length} lessons in ${visibleCourses} of ${courses.length} courses.`);
  if (published === 0) {
    console.log('DO NOT SWITCH IT ON YET: learners would see no lessons at all.');
  }
}

main().catch((e) => {
  console.error(e.message ?? e);
  process.exitCode = 1;
});
