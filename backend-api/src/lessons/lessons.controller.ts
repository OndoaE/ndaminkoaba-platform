import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { UserRole } from '@prisma/client';

import { JwtAuthGuard } from '../auth/guards/jwt-auth/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles/roles.guard';
import { Roles } from '../auth/decorators/roles/roles.decorator';
import { Audited } from '../audit-log/decorators/audited.decorator';

import { LessonsService } from './lessons.service';
import { BulkStatusLessonDto } from './dto/bulk-status-lesson.dto';
import { CreateLessonDto } from './dto/create-lesson.dto/create-lesson.dto';
import { QueryLessonDto } from './dto/query-lesson.dto/query-lesson.dto';
import { UpdateLessonDto } from './dto/update-lesson.dto/update-lesson.dto';
import { LimitedToPublished, OptionalJwtAuthGuard } from '../common/lesson-visibility/lesson-audience';

@Controller('lessons')
export class LessonsController {
  constructor(private readonly lessonsService: LessonsService) {}

  @Get()
  @UseGuards(OptionalJwtAuthGuard)
  findAll(
    @Query() query: QueryLessonDto,
    @LimitedToPublished() limited: boolean,
  ) {
    return this.lessonsService.findAll(query, limited);
  }

  // Declared before the generic ':id' route so 'bulk-status' isn't matched
  // as a lesson id.
  @Patch('bulk-status')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.ADMIN, UserRole.TEACHER)
  @Audited('Lesson')
  bulkSetStatus(@Body() dto: BulkStatusLessonDto) {
    return this.lessonsService.bulkSetStatus(dto);
  }

  @Get(':id')
  @UseGuards(OptionalJwtAuthGuard)
  findOne(
    @Param('id') id: string,
    @LimitedToPublished() limited: boolean,
  ) {
    return this.lessonsService.findOne(id, limited);
  }

  @Post()
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.ADMIN, UserRole.TEACHER)
  @Audited('Lesson')
  create(@Body() dto: CreateLessonDto) {
    return this.lessonsService.create(dto);
  }

  @Patch(':id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.ADMIN, UserRole.TEACHER)
  @Audited('Lesson')
  update(@Param('id') id: string, @Body() dto: UpdateLessonDto) {
    return this.lessonsService.update(id, dto);
  }

  @Delete(':id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.ADMIN)
  @Audited('Lesson')
  remove(@Param('id') id: string) {
    return this.lessonsService.remove(id);
  }
}