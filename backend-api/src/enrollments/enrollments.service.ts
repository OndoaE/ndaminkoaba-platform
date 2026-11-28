import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { EnrollmentStatus, Prisma, UserRole } from '@prisma/client';

import { PrismaService } from '../prisma/prisma.service';
import { ICurrentUser } from '../common/interfaces/current-user.interface';
import { CreateEnrollmentDto } from './dto/create-enrollment.dto/create-enrollment.dto';
import { QueryEnrollmentDto } from './dto/query-enrollment.dto/query-enrollment.dto';
import { UpdateEnrollmentDto } from './dto/update-enrollment.dto/update-enrollment.dto';
import { summariseEnrollment, EnrollmentForProgress } from './enrollment-progress';
import { courseWhere, lessonWhere } from '../common/lesson-visibility/lesson-visibility';

@Injectable()
export class EnrollmentsService {
  constructor(private readonly prisma: PrismaService) {}

  async create(dto: CreateEnrollmentDto) {
    const user = await this.prisma.user.findUnique({
      where: { id: dto.userId },
    });

    if (!user) {
      throw new BadRequestException('Invalid userId.');
    }

    const course = await this.prisma.course.findUnique({
      where: { id: dto.courseId },
    });

    if (!course) {
      throw new BadRequestException('Invalid courseId.');
    }

    const exists = await this.prisma.enrollment.findUnique({
      where: {
        userId_courseId: {
          userId: dto.userId,
          courseId: dto.courseId,
        },
      },
    });

    if (exists) {
      throw new ConflictException('User is already enrolled in this course.');
    }

    return this.prisma.enrollment.create({
      data: {
        userId: dto.userId,
        courseId: dto.courseId,
        status: EnrollmentStatus.ACTIVE,
        progress: 0,
      },
      include: {
        user: {
          select: {
            id: true,
            fullName: true,
            email: true,
            role: true,
          },
        },
        course: {
          include: {
            language: true,
          },
        },
      },
    });
  }

  async findAll(query: QueryEnrollmentDto, limited = false) {
    const { page = 1, limit = 10, userId, courseId } = query;
    const skip = (page - 1) * limit;

    const where: Prisma.EnrollmentWhereInput = {};
    if (limited) where.course = courseWhere(true);

    if (userId) where.userId = userId;
    if (courseId) where.courseId = courseId;

    const [enrollments, total] = await Promise.all([
      this.prisma.enrollment.findMany({
        where,
        skip,
        take: limit,
        orderBy: { startedAt: 'desc' },
        include: {
          user: {
            select: {
              id: true,
              fullName: true,
              email: true,
              role: true,
            },
          },
          course: {
            include: {
              language: true,
              modules: {
                include: {
                  // Progress is then worked out over the visible lessons.
                  lessons: limited ? { where: lessonWhere(true) } : true,
                },
              },
            },
          },
        },
      }),
      this.prisma.enrollment.count({ where }),
    ]);

    return {
      items: await this.withLiveProgress(enrollments),
      total,
      page,
      limit,
      totalPages: Math.ceil(total / limit),
    };
  }

  /// Replaces each stored progress figure with one computed from the learner's
  /// lesson records, and adds the lesson counts and latest activity the client
  /// needs. Read-only: nothing is written back.
  private async withLiveProgress<
    T extends EnrollmentForProgress & { userId: string },
  >(enrollments: T[]) {
    const userIds = [...new Set(enrollments.map((e) => e.userId))];
    const lessonIds = [
      ...new Set(
        enrollments.flatMap((e) =>
          e.course.modules.flatMap((m) => m.lessons.map((l) => l.id)),
        ),
      ),
    ];

    const filter = { userId: { in: userIds }, lessonId: { in: lessonIds } };
    const [records, views] = lessonIds.length
      ? await Promise.all([
          this.prisma.progress.findMany({
            where: filter,
            select: {
              userId: true,
              lessonId: true,
              completed: true,
              updatedAt: true,
            },
          }),
          this.prisma.lessonViewHistory.findMany({
            where: filter,
            select: { userId: true, lessonId: true, updatedAt: true },
          }),
        ])
      : [[], []];

    return enrollments.map((enrollment) => ({
      ...enrollment,
      ...summariseEnrollment(
        enrollment,
        records.filter((r) => r.userId === enrollment.userId),
        views.filter((v) => v.userId === enrollment.userId),
      ),
    }));
  }

  async findOne(id: string) {
    const enrollment = await this.prisma.enrollment.findUnique({
      where: { id },
      include: {
        user: {
          select: {
            id: true,
            fullName: true,
            email: true,
            role: true,
          },
        },
        course: {
          include: {
            language: true,
            modules: {
              include: {
                lessons: true,
              },
            },
          },
        },
      },
    });

    if (!enrollment) {
      throw new NotFoundException('Enrollment not found.');
    }

    const [summarised] = await this.withLiveProgress([enrollment]);
    return summarised;
  }

  async update(id: string, dto: UpdateEnrollmentDto) {
    await this.findOne(id);

    return this.prisma.enrollment.update({
      where: { id },
      data: {
        status: dto.status,
        progress: dto.progress,
        completedAt:
          dto.status === EnrollmentStatus.COMPLETED ? new Date() : null,
      },
      include: {
        user: {
          select: {
            id: true,
            fullName: true,
            email: true,
            role: true,
          },
        },
        course: true,
      },
    });
  }

  async remove(id: string) {
    await this.findOne(id);

    return this.prisma.enrollment.delete({
      where: { id },
    });
  }

  async findOneForUser(id: string, currentUser: ICurrentUser) {
    const enrollment = await this.findOne(id);

    const isOwner = enrollment.userId === currentUser.userId;
    const isStaff =
      currentUser.role === UserRole.ADMIN ||
      currentUser.role === UserRole.TEACHER;

    if (!isOwner && !isStaff) {
      throw new ForbiddenException('You do not have access to this record.');
    }

    return enrollment;
  }
}