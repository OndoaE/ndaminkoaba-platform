import * as path from 'path';

import { resolveUploadPath } from './certificate-files';

describe('resolveUploadPath', () => {
  const root = path.resolve('/srv/app/uploads');

  it('maps a public upload address to a file inside the uploads folder', () => {
    expect(
      resolveUploadPath('/uploads/certificates/2026/August/NDM-2026-1.pdf', root),
    ).toBe(path.join(root, 'certificates', '2026', 'August', 'NDM-2026-1.pdf'));
  });

  it('rejects addresses that do not start with /uploads/', () => {
    expect(resolveUploadPath('/etc/passwd', root)).toBeNull();
    expect(resolveUploadPath('uploads/a.pdf', root)).toBeNull();
  });

  it('rejects paths that climb out of the uploads folder', () => {
    expect(resolveUploadPath('/uploads/../secrets.txt', root)).toBeNull();
    expect(resolveUploadPath('/uploads/certificates/../../x.pdf', root)).toBeNull();
  });
});
