import { UserRole } from '@prisma/client';

import { ROLES_KEY } from '../auth/decorators/roles/roles.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles/roles.guard';
import { ChatbotKnowledgeController } from './chatbot-knowledge.controller';
import { ChatbotKnowledgeService } from './chatbot-knowledge.service';

/** Books and Bible verses must not be downloadable by the public. */
describe('chatbot knowledge export restrictions', () => {
  const routes = ChatbotKnowledgeController.prototype;

  it.each(['getBooks', 'getBooksCsv', 'getBible', 'getBibleCsv'] as const)(
    '%s is for administrators only',
    (name) => {
      expect(Reflect.getMetadata('__guards__', routes[name])).toEqual([
        JwtAuthGuard,
        RolesGuard,
      ]);
      expect(Reflect.getMetadata(ROLES_KEY, routes[name])).toEqual([
        UserRole.ADMIN,
      ]);
    },
  );

  it('leaves books and Bible verses out of the combined exports', async () => {
    const rows = () => ({ findMany: jest.fn().mockResolvedValue([]) });
    const prisma = {
      lesson: rows(),
      vocabulary: rows(),
      book: rows(),
      syllabaryEntry: rows(),
      bibleVerse: rows(),
    };
    const service = new ChatbotKnowledgeService(prisma as never);

    const json = await service.getKnowledgeBase();
    await service.getKnowledgeBaseAsCsv();

    expect(Object.keys(json.content)).toEqual([
      'lessons',
      'vocabulary',
      'syllabary',
    ]);
    expect(prisma.book.findMany).not.toHaveBeenCalled();
    expect(prisma.bibleVerse.findMany).not.toHaveBeenCalled();
  });
});
