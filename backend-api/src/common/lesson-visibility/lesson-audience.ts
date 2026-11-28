import {
  createParamDecorator,
  ExecutionContext,
  Injectable,
} from '@nestjs/common';
import { AuthGuard } from '@nestjs/passport';

import { limitedToPublished, publishedOnlyEnabled } from './lesson-visibility';

/// For public routes: recognises a signed-in staff member so they still see
/// drafts. It never rejects a request; without a valid token the caller is
/// simply a visitor. While "published lessons only" is off it does nothing.
@Injectable()
export class OptionalJwtAuthGuard extends AuthGuard('jwt') {
  async canActivate(context: ExecutionContext): Promise<boolean> {
    if (!publishedOnlyEnabled()) return true;
    try {
      await super.canActivate(context);
    } catch {
      // No token, or an expired one: treat the caller as a visitor.
    }
    return true;
  }
}

/// `true` when the caller may only see published lessons.
export const LimitedToPublished = createParamDecorator(
  (_: unknown, context: ExecutionContext) =>
    limitedToPublished(context.switchToHttp().getRequest().user),
);
