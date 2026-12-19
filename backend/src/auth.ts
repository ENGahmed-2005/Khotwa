import { Prisma, type PrismaClient, type User } from '@prisma/client';
import type { FastifyInstance, FastifyRequest } from 'fastify';
import { z } from 'zod';
import { OAuth2Client } from 'google-auth-library';
import { ApiError, unauthorized } from './errors.js';
import { hashPassword, newToken, tokenHash, verifyPassword } from './crypto.js';
import { credentialsSchema, emailSchema, passwordSchema } from './schemas.js';

export interface ResetDelivery {
  /** Adapter must deliver privately. Never log or return this token in an API response. */
  sendPasswordReset(message: { email: string; token: string; expiresAt: Date }): Promise<void>;
  /** Check SMTP availability before looking up the account, so outages do not reveal membership. */
  verifyAvailability?(): Promise<void>;
}
export interface EmailVerificationDelivery {
  /** Deliver privately. Do not log or return the code in an API response. */
  sendEmailVerification(message: { email: string; token: string; expiresAt: Date }): Promise<void>;
}
export type Clock = () => Date;

const verificationCodeSchema = z.string().regex(/^[A-Za-z0-9_-]{43}$/);
const verificationCooldownMs = 60_000;
const verificationLifetimeMs = 30 * 60_000;
const verificationRequired = () => new ApiError(403, 'EMAIL_VERIFICATION_REQUIRED', 'أكّدي بريدك الإلكتروني لإكمال تسجيل الدخول.');
const verificationInvalid = () => new ApiError(400, 'EMAIL_VERIFICATION_INVALID', 'تعذّر تأكيد البريد. تحقّقي من بيانات الدخول والرمز، أو اطلبي رمزًا جديدًا.');
const verificationCleared = {
  emailVerificationPending: false,
  emailVerificationTokenHash: null,
  emailVerificationExpiresAt: null,
  emailVerificationSentAt: null,
} as const;
export function publicUser(user: Pick<User, 'id' | 'email' | 'role'>) { return { id: user.id, email: user.email, role: user.role }; }

export class AuthService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly clock: Clock = () => new Date(),
    private readonly resetDelivery?: ResetDelivery,
    private readonly verificationDelivery?: EmailVerificationDelivery,
  ) {}

  async requireUser(request: FastifyRequest): Promise<User> {
    const token = this.bearerToken(request);
    const session = await this.prisma.authSession.findUnique({ where: { tokenHash: tokenHash(token) }, include: { user: true } });
    if (!session || session.expiresAt <= this.clock() || session.user.emailVerificationPending) throw unauthorized();
    return session.user;
  }

  bearerToken(request: FastifyRequest): string {
    const header = request.headers.authorization;
    if (!header || !/^Bearer [A-Za-z0-9_-]{43}$/.test(header)) throw unauthorized();
    return header.slice(7);
  }

  private async createSession(user: User, db: Prisma.TransactionClient = this.prisma) {
    if (user.emailVerificationPending) throw verificationRequired();
    const token = newToken();
    const expiresAt = new Date(this.clock().getTime() + 7 * 24 * 60 * 60 * 1000);
    await db.authSession.create({ data: { userId: user.id, tokenHash: tokenHash(token), expiresAt } });
    return { token, expiresAt: expiresAt.toISOString(), user: publicUser(user) };
  }

  private async sendVerification(user: Pick<User, 'id' | 'email' | 'passwordHash'>) {
    if (!this.verificationDelivery) return;
    const now = this.clock();
    const token = newToken();
    const hash = tokenHash(token);
    const expiresAt = new Date(now.getTime() + verificationLifetimeMs);
    // Claim this account's send window once. Concurrent resends do not send
    // multiple messages; rotating the digest retires the previous code.
    const changed = await this.prisma.user.updateMany({
      where: {
        id: user.id, passwordHash: user.passwordHash, emailVerificationPending: true,
        OR: [
          { emailVerificationSentAt: null },
          { emailVerificationSentAt: { lte: new Date(now.getTime() - verificationCooldownMs) } },
        ],
      },
      data: { emailVerificationTokenHash: hash, emailVerificationExpiresAt: expiresAt, emailVerificationSentAt: now },
    });
    if (!changed.count) return;
    try {
      await this.verificationDelivery.sendEmailVerification({ email: user.email, token, expiresAt });
    } catch {
      // Do not log provider details or keep the undelivered code. Keep the
      // cooldown so provider failure cannot cause unlimited resend attempts.
      await this.prisma.user.updateMany({
        where: { id: user.id, emailVerificationPending: true, emailVerificationTokenHash: hash },
        data: { emailVerificationTokenHash: null, emailVerificationExpiresAt: null },
      });
    }
  }

  registerRoutes(app: FastifyInstance, authRateLimit = 15) {
    const limited = { config: { rateLimit: { max: authRateLimit, timeWindow: '1 minute' } } };
    app.post('/v1/auth/register', limited, async (request, reply) => {
      const { email, password } = credentialsSchema.parse(request.body);
      const passwordHash = await hashPassword(password);
      try {
        const user = await this.prisma.user.create({
          data: { email, passwordHash, emailVerificationPending: Boolean(this.verificationDelivery) },
        });
        if (!user.emailVerificationPending) return reply.code(201).send(await this.createSession(user));
        await this.sendVerification(user);
        return reply.code(202).send({ verificationRequired: true });
      } catch (error) {
        if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2002') throw new ApiError(409, 'ACCOUNT_UNAVAILABLE', 'تعذر إنشاء الحساب بهذه البيانات.');
        throw error;
      }
    });

    const google = new OAuth2Client();
    app.post('/v1/auth/google', limited, async request => {
      const audience = process.env.GOOGLE_WEB_CLIENT_ID?.trim();
      if (!audience) throw new ApiError(503, 'GOOGLE_DISABLED', 'دخول Google غير مهيأ.');
      const { idToken, password } = z.strictObject({
        idToken: z.string().min(1).max(8192), password: passwordSchema.optional(),
      }).parse(request.body);
      const ticket = await google.verifyIdToken({ idToken, audience }).catch(() => undefined);
      const claims = ticket?.getPayload();
      const address = emailSchema.safeParse(claims?.email);
      if (!claims?.sub || claims.email_verified !== true || !address.success)
        throw new ApiError(401, 'GOOGLE_INVALID', 'تعذر التحقق من حساب Google.');
      const email = address.data;
      const googleSubject = claims.sub;
      const linked = await this.prisma.user.findUnique({ where: { googleSubject } });
      if (linked && linked.email === email) return this.createSession(linked);
      const user = await this.prisma.user.findUnique({ where: { email } });
      const conflict = new ApiError(409, 'GOOGLE_CONFLICT', 'استخدمي الدخول بالبريد.');
      if (linked || user?.googleSubject) throw conflict;
      if (!password) throw new ApiError(409, user ? 'GOOGLE_LINK' : 'GOOGLE_CREATE', 'أكملي إعداد الحساب.');
      if (user) {
        if (!await verifyPassword(password, user.passwordHash))
          throw new ApiError(401, 'INVALID_CREDENTIALS', 'كلمة المرور غير صحيحة.');
        const changed = await this.prisma.user.updateMany({
          where: { id: user.id, passwordHash: user.passwordHash, googleSubject: null },
          data: { googleSubject, ...verificationCleared, emailVerifiedAt: user.emailVerifiedAt ?? this.clock() },
        });
        if (!changed.count) throw conflict;
        return this.createSession({ ...user, emailVerificationPending: false });
      }
      try {
        return await this.createSession(await this.prisma.user.create({
          data: { email, googleSubject, emailVerifiedAt: this.clock(), passwordHash: await hashPassword(password) },
        }));
      } catch (error) {
        if (error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2002') throw conflict;
        throw error;
      }
    });

    // A valid scrypt hash makes a missing account follow the same password-verification path.
    const dummyHash = hashPassword(newToken());
    app.post('/v1/auth/login', limited, async (request) => {
      const { email, password } = credentialsSchema.parse(request.body);
      const user = await this.prisma.user.findUnique({ where: { email } });
      const valid = await verifyPassword(password, user?.passwordHash ?? await dummyHash);
      if (!user || !valid) throw new ApiError(401, 'INVALID_CREDENTIALS', 'البريد أو كلمة المرور غير صحيحة.');
      return this.createSession(user);
    });

    app.post('/v1/auth/email-verification/resend', limited, async (request, reply) => {
      const { email, password } = credentialsSchema.parse(request.body);
      if (!this.verificationDelivery) throw new ApiError(503, 'EMAIL_VERIFICATION_UNAVAILABLE', 'خدمة إرسال رمز تأكيد البريد غير متاحة حاليًا.');
      const user = await this.prisma.user.findUnique({ where: { email } });
      const valid = await verifyPassword(password, user?.passwordHash ?? await dummyHash);
      if (user?.emailVerificationPending && valid) await this.sendVerification(user);
      return reply.code(202).send({ message: 'إن كان الحساب ينتظر تأكيد البريد، سيصلكِ رمز التأكيد.' });
    });

    app.post('/v1/auth/email-verification/confirm', limited, async (request) => {
      const { email, password, token } = credentialsSchema.extend({ token: verificationCodeSchema }).parse(request.body);
      const user = await this.prisma.user.findUnique({ where: { email } });
      const valid = await verifyPassword(password, user?.passwordHash ?? await dummyHash);
      if (!user || !valid || !user.emailVerificationPending) throw verificationInvalid();
      return this.prisma.$transaction(async tx => {
        const now = this.clock();
        const consumed = await tx.user.updateMany({
          where: {
            id: user.id, passwordHash: user.passwordHash, emailVerificationPending: true,
            emailVerificationTokenHash: tokenHash(token), emailVerificationExpiresAt: { gt: now },
          },
          data: { ...verificationCleared, emailVerifiedAt: now },
        });
        if (!consumed.count) throw verificationInvalid();
        await tx.auditEvent.create({ data: { ownerId: user.id, action: 'account.email_verified' } });
        return this.createSession({ ...user, emailVerificationPending: false }, tx);
      });
    });

    app.get('/v1/auth/me', async request => ({ user: publicUser(await this.requireUser(request)) }));
    app.post('/v1/auth/logout', async (request, reply) => {
      await this.requireUser(request);
      await this.prisma.authSession.deleteMany({ where: { tokenHash: tokenHash(this.bearerToken(request)) } });
      return reply.code(204).send();
    });

    app.post('/v1/auth/password-reset/request', limited, async (request, reply) => {
      const { email } = z.strictObject({ email: emailSchema }).parse(request.body);
      // Fail consistently, including unknown addresses, when no mail integration exists.
      if (!this.resetDelivery) throw new ApiError(503, 'RESET_DELIVERY_UNAVAILABLE', 'خدمة استعادة الحساب غير مهيأة حاليًا.');
      try { await this.resetDelivery.verifyAvailability?.(); }
      catch { throw new ApiError(503, 'RESET_DELIVERY_UNAVAILABLE', 'خدمة استعادة الحساب غير متاحة حاليًا. حاول لاحقًا.'); }
      const user = await this.prisma.user.findUnique({ where: { email } });
      if (user) {
        const token = newToken();
        const expiresAt = new Date(this.clock().getTime() + 30 * 60 * 1000);
        const reset = await this.prisma.passwordReset.create({ data: { userId: user.id, tokenHash: tokenHash(token), expiresAt } });
        try { await this.resetDelivery.sendPasswordReset({ email, token, expiresAt }); }
        catch {
          await this.prisma.passwordReset.deleteMany({ where: { id: reset.id } });
          // Recipient-specific rejection must not disclose that an account exists.
          await this.prisma.auditEvent.create({ data: { ownerId: user.id, action: 'account.reset_delivery_failed' } });
        }
      }
      return reply.code(202).send({ message: 'إن كان الحساب مسجلاً، ستصلك تعليمات الاستعادة.' });
    });

    app.post('/v1/auth/password-reset/confirm', limited, async (request, reply) => {
      const input = z.strictObject({ token: z.string().regex(/^[A-Za-z0-9_-]{43}$/), password: passwordSchema }).parse(request.body);
      const passwordHash = await hashPassword(input.password);
      const now = this.clock();
      await this.prisma.$transaction(async tx => {
        const reset = await tx.passwordReset.findUnique({ where: { tokenHash: tokenHash(input.token) } });
        if (!reset || reset.usedAt || reset.expiresAt <= now) throw new ApiError(400, 'RESET_INVALID', 'رابط الاستعادة غير صالح أو انتهت مدته.');
        const consumed = await tx.passwordReset.updateMany({ where: { id: reset.id, usedAt: null, expiresAt: { gt: now } }, data: { usedAt: now } });
        if (consumed.count !== 1) throw new ApiError(400, 'RESET_INVALID', 'رابط الاستعادة غير صالح أو انتهت مدته.');
        await tx.user.update({
          where: { id: reset.userId },
          data: { passwordHash, emailVerificationTokenHash: null, emailVerificationExpiresAt: null, emailVerificationSentAt: null },
        });
        await tx.authSession.deleteMany({ where: { userId: reset.userId } });
        await tx.passwordReset.updateMany({ where: { userId: reset.userId, usedAt: null }, data: { usedAt: now } });
        await tx.auditEvent.create({ data: { ownerId: reset.userId, action: 'account.password_reset' } });
      });
      return reply.code(204).send();
    });

    app.delete('/v1/auth/account', limited, async (request, reply) => {
      const user = await this.requireUser(request);
      const { password } = z.strictObject({ password: passwordSchema, confirmed: z.literal(true) }).parse(request.body);
      if (!await verifyPassword(password, user.passwordHash)) throw new ApiError(401, 'INVALID_CREDENTIALS', 'كلمة المرور غير صحيحة.');
      await this.prisma.user.delete({ where: { id: user.id } });
      return reply.code(204).send();
    });
  }
}

