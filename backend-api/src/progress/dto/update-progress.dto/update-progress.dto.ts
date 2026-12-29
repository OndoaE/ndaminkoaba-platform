import { OmitType, PartialType } from '@nestjs/swagger';
import { CreateProgressDto } from '../create-progress.dto/create-progress.dto';

/// A record's learner and lesson are fixed when it is created. Accepting them
/// here would let the owner of a record move it onto another account.
export class UpdateProgressDto extends PartialType(
  OmitType(CreateProgressDto, ['userId', 'lessonId'] as const),
) {}
