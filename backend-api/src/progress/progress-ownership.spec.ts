import { ArgumentMetadata, ValidationPipe } from '@nestjs/common';

import { UpdateProgressDto } from './dto/update-progress.dto/update-progress.dto';

// The same options as main.ts.
const pipe = new ValidationPipe({
  whitelist: true,
  transform: true,
  forbidNonWhitelisted: true,
});

const body: ArgumentMetadata = { type: 'body', metatype: UpdateProgressDto };

const otherId = '3f9a2c1e-0b7d-4c55-9a43-2f1b6d8e7a10';

describe('updating a progress record', () => {
  it.each(['userId', 'lessonId'])('refuses to change %s', async (field) => {
    await expect(
      pipe.transform({ [field]: otherId, completed: true }, body),
    ).rejects.toMatchObject({
      response: { message: [`property ${field} should not exist`] },
    });
  });

  it('still accepts the fields that describe the progress', async () => {
    const dto = {
      completed: true,
      score: 80,
      attempts: 2,
      completedAt: '2026-12-29T10:00:00.000Z',
    };

    await expect(pipe.transform(dto, body)).resolves.toMatchObject(dto);
  });

  it('still checks those fields', async () => {
    await expect(pipe.transform({ score: 101 }, body)).rejects.toMatchObject({
      response: { message: ['score must not be greater than 100'] },
    });
  });
});
