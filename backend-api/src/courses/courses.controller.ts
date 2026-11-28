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

import { CoursesService } from './courses.service';
import { BulkStatusCourseDto } from './dto/bulk-status-course.dto';
import { CreateCourseDto } from './dto/create-course.dto/create-course.dto';
import { QueryCourseDto } from './dto/query-course.dto/query-course.dto';
import { UpdateCourseDto } from './dto/update-course.dto/update-course.dto';
import { LimitedToPublished, OptionalJwtAuthGuard } from '../common/lesson-visibility/lesson-audience';

@Controller('courses')
export class CoursesController {
  constructor(private readonly coursesService: CoursesService) {}

  @Get()
  @UseGuards(OptionalJwtAuthGuard)
  findAll(
    @Query() query: QueryCourseDto,
    @LimitedToPublished() limited: boolean,
  ) {
    return this.coursesService.findAll(query, limited);
  }

  // Declared before the generic ':id' route so 'bulk-status' isn't matched
  // as a course id.
  @Patch('bulk-status')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.ADMIN, UserRole.TEACHER)
  @Audited('Course')
  bulkSetStatus(@Body() dto: BulkStatusCourseDto) {
    return this.coursesService.bulkSetStatus(dto);
  }

  @Get(':id/readiness')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.ADMIN, UserRole.TEACHER)
  getReadiness(@Param('id') id: string) {
    return this.coursesService.getReadiness(id);
  }

  @Get(':id')
  @UseGuards(OptionalJwtAuthGuard)
  findOne(@Param('id') id: string) {
    return this.coursesService.findOne(id);
  }

  @Post()
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.ADMIN, UserRole.TEACHER)
  @Audited('Course')
  create(@Body() dto: CreateCourseDto) {
    return this.coursesService.create(dto);
  }

  @Patch(':id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.ADMIN, UserRole.TEACHER)
  @Audited('Course')
  update(@Param('id') id: string, @Body() dto: UpdateCourseDto) {
    return this.coursesService.update(id, dto);
  }

  @Delete(':id')
  @UseGuards(JwtAuthGuard, RolesGuard)
  @Roles(UserRole.ADMIN)
  @Audited('Course')
  remove(@Param('id') id: string) {
    return this.coursesService.remove(id);
  }
}