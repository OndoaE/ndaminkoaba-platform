import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { Prisma, UserRole } from '@prisma/client';
import * as bcrypt from 'bcrypt';
import { UpdateUserDto } from './dto/update-user.dto/update-user.dto';
import { AdminUpdateUserDto } from './dto/admin-update-user.dto/admin-update-user.dto';
import { AdminCreateUserDto } from './dto/admin-create-user.dto/admin-create-user.dto';
import { QueryUserDto } from './dto/query-user.dto/query-user.dto';
import { normalizeEmail } from '../common/utils/helpers';

type OAuthProvider = 'google';

const SAFE_USER_SELECT = {
  id: true,
  fullName: true,
  email: true,
  role: true,
  isActive: true,
  phone: true,
  profileImage: true,
  lastLogin: true,
  createdAt: true,
  updatedAt: true,
} as const;

@Injectable()
export class UsersService {
  constructor(private readonly prisma: PrismaService) {}

  async findByEmail(email: string) {
    return this.prisma.user.findUnique({
      where: { email: normalizeEmail(email) },
    });
  }

  async findSafeById(id: string) {
    const user = await this.prisma.user.findUnique({
      where: { id },
      select: SAFE_USER_SELECT,
    });

    if (!user) {
      throw new NotFoundException('User not found.');
    }

    return user;
  }

  async createUser(data: {
    fullName: string;
    email: string;
    passwordHash: string;
    role?: UserRole;
  }) {
    return this.prisma.user.create({
      data: {
        fullName: data.fullName,
        email: normalizeEmail(data.email),
        passwordHash: data.passwordHash,
        role: data.role ?? UserRole.LEARNER,
      },
    });
  }

  /**
   * Used by `POST /auth/google`. Looks up by the provider's own id first
   * (fast path for repeat OAuth logins), then falls back to email so a
   * learner who already has a password account doesn't end up with a
   * second, disconnected account just because they tried the OAuth button
   * once — the provider id gets linked onto their existing account instead.
   * Only creates a brand-new user if neither matches.
   */
  async findOrCreateOAuthUser(params: {
    provider: OAuthProvider;
    providerId: string;
    email: string;
    fullName: string;
  }) {
    const email = normalizeEmail(params.email);
    const providerData: { googleId: string } = { googleId: params.providerId };

    const existingByProvider = await this.prisma.user.findUnique({
      where: { googleId: params.providerId },
    });

    if (existingByProvider) {
      return existingByProvider;
    }

    const existingByEmail = await this.prisma.user.findUnique({
      where: { email },
    });

    if (existingByEmail) {
      return this.prisma.user.update({
        where: { id: existingByEmail.id },
        data: providerData,
      });
    }

    return this.prisma.user.create({
      data: {
        fullName: params.fullName,
        email,
        role: UserRole.LEARNER,
        ...providerData,
      },
    });
  }

  async recordLogin(id: string) {
    return this.prisma.user.update({
      where: { id },
      data: { lastLogin: new Date() },
    });
  }

  async updateSelf(id: string, dto: UpdateUserDto) {
    const data: { fullName?: string; passwordHash?: string; profileImage?: string } = {};

    if (dto.fullName) {
      data.fullName = dto.fullName;
    }

    if (dto.password) {
      data.passwordHash = await bcrypt.hash(dto.password, 10);
    }

    if (dto.profileImage) {
      data.profileImage = dto.profileImage;
    }

    await this.findSafeById(id);

    return this.prisma.user.update({
      where: { id },
      data,
      select: SAFE_USER_SELECT,
    });
  }

  async findAll(query: QueryUserDto) {
    const { page = 1, limit = 20, role, search } = query;
    const skip = (page - 1) * limit;

    const where: Prisma.UserWhereInput = {};
    if (role) where.role = role;
    if (search) {
      where.OR = [
        { fullName: { contains: search, mode: 'insensitive' } },
        { email: { contains: search, mode: 'insensitive' } },
      ];
    }

    const [items, total] = await Promise.all([
      this.prisma.user.findMany({
        where,
        skip,
        take: limit,
        orderBy: { createdAt: 'desc' },
        select: SAFE_USER_SELECT,
      }),
      this.prisma.user.count({ where }),
    ]);

    return { items, total, page, limit, totalPages: Math.ceil(total / limit) };
  }

  async adminCreate(dto: AdminCreateUserDto) {
    const existing = await this.findByEmail(dto.email);

    if (existing) {
      throw new BadRequestException('Email already exists.');
    }

    const passwordHash = await bcrypt.hash(dto.password, 10);

    return this.prisma.user.create({
      data: {
        fullName: dto.fullName,
        email: normalizeEmail(dto.email),
        passwordHash,
        role: dto.role ?? UserRole.LEARNER,
      },
      select: SAFE_USER_SELECT,
    });
  }

  async adminUpdate(id: string, dto: AdminUpdateUserDto) {
    const current = await this.findSafeById(id);

    const fullName = dto.fullName?.trim();
    if (dto.fullName !== undefined && !fullName) {
      throw new BadRequestException('Full name cannot be empty.');
    }

    let email: string | undefined;
    if (dto.email !== undefined) {
      email = normalizeEmail(dto.email);
      if (email !== current.email) {
        const taken = await this.findByEmail(email);
        if (taken && taken.id !== id) {
          throw new BadRequestException('Email already exists.');
        }
      }
    }

    // An empty phone clears it; leaving it out leaves it as it is.
    const phone = dto.phone === undefined ? undefined : dto.phone.trim() || null;

    // An admin-set password replaces the current one (works for accounts that
    // only ever signed in with Google too).
    const passwordHash = dto.password ? await bcrypt.hash(dto.password, 10) : undefined;

    return this.prisma.user.update({
      where: { id },
      data: {
        fullName,
        email,
        phone,
        passwordHash,
        role: dto.role,
        isActive: dto.isActive,
      },
      select: SAFE_USER_SELECT,
    });
  }

  async remove(id: string) {
    await this.findSafeById(id);

    // No onDelete override on User's relations (schema-wide RESTRICT
    // convention), so this throws a P2003 for any user with existing
    // courses/progress/etc. — the global HttpExceptionFilter turns that
    // into a friendly 409 rather than a bare 500.
    await this.prisma.user.delete({ where: { id } });
  }
}