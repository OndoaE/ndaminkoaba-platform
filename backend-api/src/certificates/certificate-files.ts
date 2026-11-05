import * as path from 'path';

const UPLOAD_PREFIX = '/uploads/';

/**
 * Absolute path of a stored upload given its public address
 * ("/uploads/certificates/2026/August/NDM-2026-123456.pdf"), or null when the
 * address does not point inside the uploads folder.
 */
export function resolveUploadPath(
  publicUrl: string,
  uploadsRoot: string = path.join(process.cwd(), 'uploads'),
): string | null {
  if (!publicUrl.startsWith(UPLOAD_PREFIX)) return null;

  const root = path.resolve(uploadsRoot);
  const resolved = path.resolve(root, publicUrl.slice(UPLOAD_PREFIX.length));

  return resolved.startsWith(root + path.sep) ? resolved : null;
}
