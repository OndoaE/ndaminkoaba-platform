import {
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
  NotFoundException,
} from '@nestjs/common';
import { map } from 'rxjs/operators';

import {
  HIDDEN,
  hideUnpublishedLessons,
  limitedToPublished,
} from './lesson-visibility';

/// Safety net for the "published lessons only" setting. The main lists are
/// filtered in their queries (so totals stay right); this also catches lessons
/// nested inside other records. It does nothing while the setting is off.
///
/// Register it after ResponseInterceptor so it sees the handler's own result.
/// Only reads are filtered: a write has already happened by the time its
/// response is built.
@Injectable()
export class PublishedLessonsInterceptor implements NestInterceptor {
  intercept(context: ExecutionContext, next: CallHandler) {
    const request = context.switchToHttp().getRequest();
    if (request.method !== 'GET' || !limitedToPublished(request.user)) {
      return next.handle();
    }

    return next.handle().pipe(
      map((body) => {
        const visible = hideUnpublishedLessons(body);
        if (visible === HIDDEN) throw new NotFoundException('Not found.');
        return visible;
      }),
    );
  }
}
