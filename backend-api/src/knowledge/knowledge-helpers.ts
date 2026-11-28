/**
 * Small pure helpers used by KnowledgeService (kept separate so they can be
 * unit-tested without a database).
 */

/**
 * True when a lesson/page text looks like real prose rather than a placeholder
 * typed while a draft was being created (e.g. "bjkbcvljbnlwcbljknbljwkcv").
 * Six separate words is a deliberately low bar. Some placeholders are random
 * typing broken up by spaces ("n,vn c; ;wcv ..."), so at least a quarter of the
 * words must also contain a vowel. A chart of letters or digraphs ("b d f g
 * kp mb") is real content even without vowels. This only rejects text that
 * cannot teach anything; it does not judge whether a lesson is correct.
 */
export function hasRealText(text: string | null | undefined): boolean {
  if (!text) return false;
  const words = text.trim().split(/\s+/).filter((w) => w.length > 0);
  if (words.length < 6) return false;

  // Compare plain letters: drop tone marks and Markdown emphasis.
  const lettered = words
    .map((w) => w.normalize('NFD').replace(/[\p{M}*_]/gu, ''))
    .filter((w) => /\p{L}/u.test(w));
  if (lettered.length === 0) return false;
  if (lettered.every((w) => /^\p{L}{1,3}$/u.test(w))) return true;

  const withVowel = lettered.filter((w) => /[aeiou\u025B\u0254\u0259\u0289\u0268]/i.test(w));
  return withVowel.length * 4 >= lettered.length;
}

const SYLLABARY_INTENT =
  /\b(syllab\w*|alphabet\w*|letters?|lettres?|consonn?ants?|consonnes?|vowels?|voyelles?|literacy|alphab\w*)\b/i;

/** True when the learner is asking about the syllabary / alphabet / a letter. */
export function detectSyllabaryIntent(prompt: string): boolean {
  return SYLLABARY_INTENT.test(prompt);
}

/**
 * Finds which known syllabary letters (consonants, or vowels for vowel-only
 * letters) the prompt names. Matching is whole-token and case-insensitive so a
 * request like "the letter H" or "la lettre dz" resolves to the stored letter.
 */
export function extractLetterCandidates(prompt: string, knownLetters: string[]): string[] {
  const tokens = prompt
    .split(/[\s"“”'‘’.,;:!?()\[\]{}\/\\-]+/)
    .map((t) => t.trim().toLowerCase())
    .filter((t) => t.length > 0 && t.length <= 3);
  const found = new Set<string>();
  for (const letter of knownLetters) {
    if (!letter) continue;
    if (tokens.includes(letter.toLowerCase())) found.add(letter);
  }
  return [...found];
}

/** Shortens long free text so a handful of pages cannot flood the model context. */
export function clip(text: string | null | undefined, max = 600): string {
  if (!text) return '';
  const t = text.trim();
  return t.length <= max ? t : `${t.slice(0, max).trimEnd()}…`;
}
