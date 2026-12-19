import { randomBytes, randomUUID } from 'node:crypto';
import { PrismaClient } from '@prisma/client';
import { afterAll, beforeAll, expect, it, vi } from 'vitest';
import { buildApp } from '../src/app.js';
import { tokenHash } from '../src/crypto.js';
import { verificationDeliveryFromEnvironment } from '../src/mail/verification-delivery.js';

const prefix = 'test-verify-' + randomUUID();
const credentials = (suffix: string) => ({ email: `${prefix}-${suffix}@example.test`, password: 'Synthetic-Password-1234' });
const storageKey = randomBytes(32);
let prisma: PrismaClient;

beforeAll(async () => {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) throw new Error('TEST_DATABASE_URL is required for verification integration tests');
  prisma = new PrismaClient({ datasources: { db: { url } }, log: [] });
  await prisma.$connect();
});

afterAll(async () => {
  if (prisma) {
    await prisma.user.deleteMany({ where: { email: { startsWith: prefix } } });
    await prisma.$disconnect();
  }
});

it('keeps legacy accounts working and lets a new account sign in only after receiving and using its code', async () => {
  const legacy = await buildApp({ prisma, storageKey });
  const existing = credentials('legacy');
  try {
    expect((await legacy.inject({ method: 'POST', url: '/v1/auth/register', payload: existing })).statusCode).toBe(201);
  } finally { await legacy.close(); }

  const sent: { email: string; token: string; expiresAt: Date }[] = [];
  const app = await buildApp({ prisma, storageKey, verificationDelivery: {
    async sendEmailVerification(m) { sent.push(m); },
  } });
  const signup = credentials('signup');
  const post = (suffix: string, payload: object) => app.inject({ method: 'POST', url: '/v1/auth/' + suffix, payload });
  try {
    expect((await post('login', existing)).statusCode).toBe(200);
    const register = await post('register', signup);
    expect(register.statusCode).toBe(202);
    expect(register.json()).toEqual({ verificationRequired: true });
    expect(sent).toHaveLength(1);
    const message = sent[0]!;
    expect(message.email).toBe(signup.email);
    expect(register.body).not.toContain(message.token);
    const user = await prisma.user.findUniqueOrThrow({ where: { email: signup.email } });
    expect(user.emailVerificationTokenHash).toBe(tokenHash(message.token));
    expect(await prisma.authSession.count({ where: { userId: user.id } })).toBe(0);
    expect((await post('login', signup)).json().error.code).toBe('EMAIL_VERIFICATION_REQUIRED');
    const confirmed = await post('email-verification/confirm', { ...signup, token: message.token });
    expect(confirmed.statusCode).toBe(200);
    const { token } = confirmed.json<{ token: string }>();
    expect((await app.inject({ url: '/v1/auth/me', headers: { authorization: 'Bearer ' + token } })).statusCode).toBe(200);
    const cleared = await prisma.user.findUniqueOrThrow({ where: { id: user.id } });
    expect(cleared.emailVerifiedAt).toBeInstanceOf(Date);
    expect(cleared.emailVerificationPending).toBe(false);
    expect(cleared.emailVerificationTokenHash).toBeNull();
    expect((await post('login', signup)).statusCode).toBe(200);
    expect((await post('email-verification/confirm', { ...signup, token: message.token })).statusCode).toBe(400);
  } finally { await app.close(); }
});

it('resends after the cooldown and completes the pending account with the newly supplied code', async () => {
  const sent: string[] = [];
  let now = Date.now();
  const app = await buildApp({ prisma, storageKey, clock: () => new Date(now), verificationDelivery: {
    async sendEmailVerification(m) { sent.push(m.token); },
  } });
  const signup = credentials('resend');
  const post = (suffix: string, payload: object) => app.inject({ method: 'POST', url: '/v1/auth/' + suffix, payload });
  try {
    expect((await post('register', signup)).statusCode).toBe(202);
    expect((await post('email-verification/resend', signup)).statusCode).toBe(202);
    expect(sent).toHaveLength(1);
    now += 30 * 60_000;
    expect((await post('email-verification/confirm', { ...signup, token: sent[0] })).statusCode).toBe(400);
    expect((await post('email-verification/resend', signup)).statusCode).toBe(202);
    expect(sent).toHaveLength(2);
    expect(sent[1]).not.toBe(sent[0]);
    expect((await post('email-verification/confirm', { ...signup, token: sent[1] })).statusCode).toBe(200);
  } finally { await app.close(); }
});

it('keeps a registration pending if the mail provider rejects the send', async () => {
  const app = await buildApp({ prisma, storageKey, verificationDelivery: {
    async sendEmailVerification() { throw new Error('synthetic provider rejection'); },
  } });
  try {
    const signup = credentials('delivery-failure');
    const res = await app.inject({ method: 'POST', url: '/v1/auth/register', payload: signup });
    expect(res.statusCode).toBe(202);
    expect(res.json()).toEqual({ verificationRequired: true });
    const pending = await prisma.user.findUniqueOrThrow({ where: { email: signup.email } });
    expect(pending.emailVerificationPending).toBe(true);
    expect(pending.emailVerificationTokenHash).toBeNull();
    expect(await prisma.authSession.count({ where: { userId: pending.id } })).toBe(0);
  } finally { await app.close(); }
});

it('keeps accounts pending after a password reset even with mail delivery later disabled', async () => {
  let resetToken = '';
  const signup = credentials('reset');
  const ready = await buildApp({ prisma, storageKey, verificationDelivery: {
    async sendEmailVerification() {},
  } });
  try {
    expect((await ready.inject({ method: 'POST', url: '/v1/auth/register', payload: signup })).statusCode).toBe(202);
  } finally { await ready.close(); }

  const app = await buildApp({ prisma, storageKey, resetDelivery: {
    async sendPasswordReset(m) { resetToken = m.token; },
  } });
  const post = (suffix: string, payload: object) => app.inject({ method: 'POST', url: '/v1/auth/' + suffix, payload });
  try {
    expect((await post('login', signup)).json().error.code).toBe('EMAIL_VERIFICATION_REQUIRED');
    expect((await post('password-reset/request', { email: signup.email })).statusCode).toBe(202);
    const password = 'Updated-Synthetic-Password-1234';
    expect((await post('password-reset/confirm', { token: resetToken, password })).statusCode).toBe(204);
    expect((await post('login', { email: signup.email, password })).json().error.code).toBe('EMAIL_VERIFICATION_REQUIRED');
    const user = await prisma.user.findUniqueOrThrow({ where: { email: signup.email } });
    expect(user.emailVerificationPending).toBe(true);
    expect(user.emailVerificationTokenHash).toBeNull();
  } finally { await app.close(); }
});

it('uses only the verification template and fields in the EmailJS adapter', async () => {
  const env = {
    EMAIL_VERIFICATION_ENABLED: 'true', EMAILJS_SERVICE_ID: 'service_synthetic',
    EMAILJS_PUBLIC_KEY: 'public_synthetic', EMAILJS_PRIVATE_KEY: 'private_synthetic',
    EMAILJS_VERIFICATION_TEMPLATE_ID: 'template_verification_synthetic', EMAILJS_TEMPLATE_ID: 'template_reset_synthetic',
  };
  expect(verificationDeliveryFromEnvironment({})).toBeUndefined();
  expect(() => verificationDeliveryFromEnvironment({ ...env, EMAILJS_VERIFICATION_TEMPLATE_ID: env.EMAILJS_TEMPLATE_ID })).toThrow();
  const request = vi.fn(async () => new Response(null, { status: 200 }));
  vi.stubGlobal('fetch', request);
  try {
    const message = { email: credentials('adapter').email, token: 'a'.repeat(43), expiresAt: new Date('2026-12-19T13:00:00Z') };
    await verificationDeliveryFromEnvironment(env)!.sendEmailVerification(message);
    expect(request).toHaveBeenCalledOnce();
    expect(request).toHaveBeenCalledWith('https://api.emailjs.com/api/v1.0/email/send', expect.objectContaining({
      method: 'POST',
      body: JSON.stringify({
        service_id: env.EMAILJS_SERVICE_ID, template_id: env.EMAILJS_VERIFICATION_TEMPLATE_ID,
        user_id: env.EMAILJS_PUBLIC_KEY, accessToken: env.EMAILJS_PRIVATE_KEY,
        template_params: { to_email: message.email, verification_code: message.token, expires_at: message.expiresAt.toISOString() },
      }),
    }));
  } finally { vi.unstubAllGlobals(); }
});
