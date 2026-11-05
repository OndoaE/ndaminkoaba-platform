import { IsIn, IsOptional, IsUUID } from 'class-validator';
import { PaginationDto } from '../../../common/dto/pagination.dto';

export class QueryNnangaChatDto extends PaginationDto {
  @IsOptional()
  @IsUUID()
  userId?: string;

  /** An administrator may ask for everyone's conversations (moderation screen). */
  @IsOptional()
  @IsIn(['all'])
  scope?: 'all';
}